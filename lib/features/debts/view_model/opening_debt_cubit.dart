import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/field_error.dart';
import '../../../core/utils/day_clock.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../../sales/data/sales_repository.dart';
import '../../sales/model/opening_debt_draft.dart';
import 'opening_debt_state.dart';

class OpeningDebtCubit extends Cubit<OpeningDebtState> {
  final SalesRepository repository;
  final DateTime Function() now;

  OpeningDebtCubit({required this.repository, this.now = DateTime.now})
    : super(OpeningDebtState(owedSince: _day(now())));

  static DateTime _day(DateTime clock) =>
      DateTime(clock.year, clock.month, clock.day);

  DateTime get today => _day(now());

  Future<void> start() async {
    emit(
      state.copyWith(status: OpeningDebtStatus.loading, failure: () => null),
    );
    final result = await repository.getCustomers();
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: OpeningDebtStatus.loadFailed,
          failure: () => failure,
        ),
        (customers) => state.copyWith(
          customers: customers,
          status: OpeningDebtStatus.editing,
        ),
      ),
    );
  }

  void fieldChanged(OpeningDebtField field, String text) {
    if ((state.input[field] ?? '') == text) return;
    final input = {...state.input, field: text};
    var phoneFromMatch =
        field != OpeningDebtField.phone && state.phoneFromMatch;
    if (field == OpeningDebtField.customerName) {
      final match = state.copyWith(input: input).match;
      if (match != state.match) {
        if (phoneFromMatch) input[OpeningDebtField.phone] = '';
        final phone = match?.phone ?? '';
        phoneFromMatch =
            phone.isNotEmpty &&
            (input[OpeningDebtField.phone] ?? '').trim().isEmpty;
        if (phoneFromMatch) input[OpeningDebtField.phone] = phone;
      }
    }
    emit(
      state.copyWith(
        input: input,
        errors: {...state.errors}..remove(field),
        phoneFromMatch: phoneFromMatch,
      ),
    );
  }

  void owedSinceChanged(DateTime day) {
    final picked = _day(day);
    if (picked.isAfter(today)) return;
    emit(state.copyWith(owedSince: picked));
  }

  Future<void> submit() async {
    if (state.isBusy) return;
    final errors = <OpeningDebtField, FieldError>{};
    final name = state.text(OpeningDebtField.customerName);
    if (name.isEmpty) {
      errors[OpeningDebtField.customerName] = FieldError.required;
    }
    final amountText = state.text(OpeningDebtField.amount);
    final pounds = DigitsInputFormatter.wholeNumber(amountText);
    if (amountText.isEmpty) {
      errors[OpeningDebtField.amount] = FieldError.required;
    } else if (pounds == null || pounds <= 0) {
      errors[OpeningDebtField.amount] = FieldError.invalidNumber;
    }
    if (errors.isNotEmpty) {
      emit(state.copyWith(errors: errors, status: OpeningDebtStatus.editing));
      return;
    }
    final phone = state.text(OpeningDebtField.phone);
    final plate = state.text(OpeningDebtField.plate);
    emit(
      state.copyWith(errors: const {}, status: OpeningDebtStatus.inProgress),
    );
    final result = await repository.addOpeningDebt(
      OpeningDebtDraft(
        customerId: state.match?.id,
        customerName: name,
        phone: phone.isEmpty ? null : phone,
        plate: plate.isEmpty ? null : plate,
        amount: Money.pounds(pounds!),
        owedSince: atClockOn(state.owedSince, now()),
      ),
    );
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: OpeningDebtStatus.failed,
          failure: () => failure,
        ),
        (id) => state.copyWith(
          status: OpeningDebtStatus.saved,
          savedCustomerId: id,
        ),
      ),
    );
  }
}
