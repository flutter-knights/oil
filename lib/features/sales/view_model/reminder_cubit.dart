import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/sales_repository.dart';
import '../model/reminder.dart';
import 'reminder_state.dart';

class ReminderCubit extends Cubit<ReminderState> {
  final SalesRepository repository;

  ReminderCubit({required this.repository}) : super(const ReminderState());

  void start(ReminderTarget target) {
    final stored = target.remindOn;
    final chip = stored == null
        ? null
        : ReminderSpan.matching(target.changedOn, stored);
    emit(
      ReminderState(
        target: target,
        pick: ReminderPick(
          on: true,
          span: chip,
          day: chip == null ? stored : null,
        ),
      ),
    );
  }

  void toggled(bool on) => emit(state.copyWith(pick: state.pick.withOn(on)));

  void spanPicked(ReminderSpan span) =>
      emit(state.copyWith(pick: state.pick.withSpan(span)));

  void dayPicked(DateTime day) =>
      emit(state.copyWith(pick: state.pick.withDay(day)));

  void phoneChanged(String text) => emit(state.copyWith(phone: text));

  Future<void> save() async {
    final target = state.target;
    if (target == null || state.isBusy) return;
    emit(state.copyWith(status: ReminderStatus.inProgress));
    final phone = state.needsPhone ? state.phone : null;
    final result = await switch (target.saleId) {
      final saleId? => repository.setReminder(
        saleId,
        target.kind,
        state.remindOn,
        phone: phone,
      ),
      null => repository.rescheduleReminder(
        target.reminderId!,
        state.remindOn,
        phone: phone,
      ),
    };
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
