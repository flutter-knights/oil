import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/field_error.dart';
import '../../../core/utils/day_clock.dart';
import '../../products/model/oil_change.dart';
import '../data/sales_repository.dart';
import '../model/customer.dart';
import '../model/reminder.dart';
import '../model/reminder_draft.dart';
import 'new_reminder_state.dart';

class NewReminderCubit extends Cubit<NewReminderState> {
  final SalesRepository repository;
  final DateTime Function() now;

  NewReminderCubit({required this.repository, this.now = DateTime.now})
    : super(NewReminderState(changedOn: dateOnly(now())));

  DateTime get today => dateOnly(now());

  DateTime get firstChangeDay =>
      DateTime(today.year - 1, today.month, today.day);

  Future<void> start({int? customerId}) async {
    emit(
      state.copyWith(
        presetId: customerId,
        status: NewReminderStatus.loading,
        failure: () => null,
      ),
    );
    final result = await repository.getCustomers();
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: NewReminderStatus.loadFailed,
          failure: () => failure,
        ),
      ),
      (customers) {
        emit(
          state.copyWith(
            customers: customers,
            status: NewReminderStatus.editing,
          ),
        );
        final preset = customers
            .where((customer) => customer.id == state.presetId)
            .firstOrNull;
        if (preset != null) {
          fieldChanged(NewReminderField.customerName, preset.name);
        }
      },
    );
  }

  void fieldChanged(NewReminderField field, String text) {
    if ((state.input[field] ?? '') == text) return;
    final input = {...state.input, field: text};
    var phoneFromMatch =
        field != NewReminderField.phone && state.phoneFromMatch;
    if (field == NewReminderField.customerName) {
      final filled = phoneAfterMatch(
        before: state.match,
        after: state.copyWith(input: input).match,
        phone: input[NewReminderField.phone] ?? '',
        fromMatch: phoneFromMatch,
      );
      input[NewReminderField.phone] = filled.phone;
      phoneFromMatch = filled.fromMatch;
    }
    emit(
      state.copyWith(
        input: input,
        errors: {...state.errors}..remove(field),
        phoneFromMatch: phoneFromMatch,
      ),
    );
  }

  void kindChanged(OilKind kind) => emit(state.copyWith(kind: kind));

  void changedOnPicked(DateTime day) {
    final picked = dateOnly(day);
    if (picked.isAfter(today) || picked.isBefore(firstChangeDay)) return;
    emit(state.copyWith(changedOn: picked));
  }

  void spanPicked(ReminderSpan span) =>
      emit(state.copyWith(pick: state.pick.withSpan(span)));

  void dayPicked(DateTime day) =>
      emit(state.copyWith(pick: state.pick.withDay(day)));

  Future<void> submit() async {
    if (state.isBusy) return;
    final name = state.text(NewReminderField.customerName);
    if (name.isEmpty) {
      emit(
        state.copyWith(
          errors: {NewReminderField.customerName: FieldError.required},
          status: NewReminderStatus.editing,
        ),
      );
      return;
    }
    final phone = state.text(NewReminderField.phone);
    final plate = state.text(NewReminderField.plate);
    emit(
      state.copyWith(errors: const {}, status: NewReminderStatus.inProgress),
    );
    final result = await repository.addReminder(
      ReminderDraft(
        customerId: state.match?.id,
        customerName: name,
        phone: phone.isEmpty ? null : phone,
        plate: plate.isEmpty ? null : plate,
        kind: state.kind,
        changedOn: state.changedOn,
        remindOn: state.remindOn!,
      ),
    );
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: NewReminderStatus.failed,
          failure: () => failure,
        ),
        (_) => state.copyWith(status: NewReminderStatus.saved),
      ),
    );
  }
}
