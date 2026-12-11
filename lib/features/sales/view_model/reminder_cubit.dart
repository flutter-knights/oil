import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/day_clock.dart';
import '../../products/model/oil_change.dart';
import '../data/sales_repository.dart';
import '../model/reminder.dart';
import 'reminder_state.dart';

class ReminderCubit extends Cubit<ReminderState> {
  final SalesRepository repository;

  ReminderCubit({required this.repository}) : super(const ReminderState());

  void start(ReminderTarget target) {
    final stored = target.remindOn;
    final chip = stored == null
        ? ReminderSpan.forMonths(intervalMonths(target.oilGrade))
        : ReminderSpan.matching(target.saleDay, stored);
    emit(
      ReminderState(
        target: target,
        span: chip,
        day: chip == null ? stored : null,
      ),
    );
  }

  void toggled(bool on) => emit(state.copyWith(on: on));

  void spanPicked(ReminderSpan span) =>
      emit(state.copyWith(span: span, day: () => null));

  void dayPicked(DateTime day) =>
      emit(state.copyWith(day: () => dateOnly(day)));

  void phoneChanged(String text) => emit(state.copyWith(phone: text));

  Future<void> save() async {
    final target = state.target;
    if (target == null || state.isBusy) return;
    emit(state.copyWith(status: ReminderStatus.inProgress));
    final result = await repository.setReminder(
      target.saleId,
      state.remindOn,
      phone: state.needsPhone ? state.phone : null,
    );
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: ReminderStatus.failed,
          failure: () => failure,
        ),
        (_) => state.copyWith(status: ReminderStatus.saved),
      ),
    );
  }
}
