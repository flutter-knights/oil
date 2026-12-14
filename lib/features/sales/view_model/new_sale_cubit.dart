import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/day_clock.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../../products/data/products_repository.dart';
import '../../products/model/oil_change.dart';
import '../data/sales_repository.dart';
import '../model/customer.dart';
import '../model/reminder.dart';
import '../model/sale_draft.dart';
import '../model/sale_line.dart';
import 'new_sale_state.dart';

class NewSaleCubit extends Cubit<NewSaleState> {
  final SalesRepository repository;
  final ProductsRepository productsRepository;
  final DateTime Function() now;

  NewSaleCubit({
    required this.repository,
    required this.productsRepository,
    this.now = DateTime.now,
  }) : super(const NewSaleState());

  Future<void> start({DateTime? day}) async {
    emit(
      state.copyWith(
        status: NewSaleStatus.loading,
        failure: () => null,
        day: day,
        today: dateOnly(now()),
      ),
    );
    final (customers, products) = await (
      repository.getCustomers(),
      productsRepository.getAll(),
    ).wait;
    if (isClosed) return;
    emit(
      customers.fold(
        _loadFailed,
        (customers) => products.fold(
          _loadFailed,
          (products) => state.copyWith(
            customers: customers,
            products: [
              for (final product in products)
                if (!product.isStopped) product,
            ],
            status: NewSaleStatus.editing,
          ),
        ),
      ),
    );
  }

  void fieldChanged(SaleField field, String text) {
    if ((state.input[field] ?? '') == text) return;
    final input = {...state.input, field: text};
    var phoneFromMatch = field != SaleField.phone && state.phoneFromMatch;
    if (field == SaleField.customerName) {
      final filled = phoneAfterMatch(
        before: state.match,
        after: state.copyWith(input: input).match,
        phone: input[SaleField.phone] ?? '',
        fromMatch: phoneFromMatch,
      );
      input[SaleField.phone] = filled.phone;
      phoneFromMatch = filled.fromMatch;
    }
    emit(
      state.copyWith(
        input: input,
        errors: _cleared(field),
        phoneFromMatch: phoneFromMatch,
      ),
    );
  }

  void paymentChanged(bool isDebt) {
    if (state.isDebt == isDebt) return;
    emit(
      state.copyWith(
        isDebt: isDebt,
        errors: {...state.errors}
          ..remove(SaleField.plate)
          ..remove(SaleField.paidNow),
      ),
    );
  }

  void reminderToggled(OilKind kind, bool on) =>
      _picked(kind, state.pick(kind).withOn(on));

  void reminderSpanPicked(OilKind kind, ReminderSpan span) =>
      _picked(kind, state.pick(kind).withSpan(span));

  void reminderDayPicked(OilKind kind, DateTime day) =>
      _picked(kind, state.pick(kind).withDay(day));

  void addLine(SaleLine line) => _place(line, null);

  void updateLine(int index, SaleLine line) => _place(line, index);

  void removeLine(int index) {
    emit(state.copyWith(lines: [...state.lines]..removeAt(index)));
  }

  void confirmShortage() {
    final line = state.pending;
    if (line == null) return;
    emit(
      _withLine(line, state.pendingIndex).copyWith(
        status: NewSaleStatus.editing,
        pending: () => null,
        pendingIndex: () => null,
      ),
    );
  }

  void cancelShortage() {
    emit(
      state.copyWith(
        status: NewSaleStatus.editing,
        pending: () => null,
        pendingIndex: () => null,
      ),
    );
  }

  Future<void> submit() async {
    if (state.isBusy) return;
    emit(state.copyWith(today: dateOnly(now())));
    final errors = <SaleField, FieldError>{};
    final draft = _validate(errors);
    if (draft == null) {
      emit(state.copyWith(errors: errors, status: NewSaleStatus.editing));
      return;
    }
    emit(state.copyWith(errors: const {}, status: NewSaleStatus.inProgress));
    final result = await repository.add(draft);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: NewSaleStatus.failed,
          failure: () => failure,
        ),
        (id) => state.copyWith(status: NewSaleStatus.saved, savedId: id),
      ),
    );
  }

  void _picked(OilKind kind, ReminderPick pick) =>
      emit(state.copyWith(reminders: {...state.reminders, kind: pick}));

  void _place(SaleLine line, int? index) {
    final staged = state.copyWith(
      pending: () => line,
      pendingIndex: () => index,
    );
    emit(
      staged.pendingShortage == null
          ? _withLine(line, index)
          : staged.copyWith(status: NewSaleStatus.confirmShortage),
    );
  }

  NewSaleState _withLine(SaleLine line, int? index) => state.copyWith(
    lines: index == null
        ? [...state.lines, line]
        : ([...state.lines]..[index] = line),
    errors: _cleared(SaleField.lines),
  );

  NewSaleState _loadFailed(Failure failure) =>
      state.copyWith(status: NewSaleStatus.loadFailed, failure: () => failure);

  Map<SaleField, FieldError>? _cleared(SaleField field) =>
      state.errors.containsKey(field)
      ? ({...state.errors}..remove(field))
      : null;

  SaleDraft? _validate(Map<SaleField, FieldError> errors) {
    final name = state.text(SaleField.customerName);
    final plate = state.text(SaleField.plate);
    final phone = state.text(SaleField.phone);
    if (name.isEmpty) errors[SaleField.customerName] = FieldError.required;
    if (state.lines.isEmpty) errors[SaleField.lines] = FieldError.required;
    if (state.isDebt) {
      if (plate.isEmpty) errors[SaleField.plate] = FieldError.required;
      final paid = state.text(SaleField.paidNow);
      final pounds = paid.isEmpty ? 0 : DigitsInputFormatter.wholeNumber(paid);
      if (pounds == null || pounds < 0) {
        errors[SaleField.paidNow] = FieldError.invalidNumber;
      } else if (state.lines.isNotEmpty &&
          Money.pounds(pounds).compareTo(state.total) >= 0) {
        errors[SaleField.paidNow] = FieldError.tooLarge;
      }
    }
    if (errors.isNotEmpty) return null;
    final clock = now();
    final soldAt = switch (state.day) {
      final day? => atClockOn(day, clock),
      null => clock,
    };
    return SaleDraft(
      customerId: state.match?.id,
      customerName: name,
      phone: (state.isDebt || state.asksReminderPhone) && phone.isNotEmpty
          ? phone
          : null,
      isDebt: state.isDebt,
      plate: state.isDebt ? plate : null,
      paidNow: state.isDebt ? state.paidNow : Money.zero,
      lines: state.lines,
      soldAt: soldAt,
      remindOn: state.remindFrom(dateOnly(soldAt)),
    );
  }
}
