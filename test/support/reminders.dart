import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:oil/features/reminders/model/reminder_entry.dart';
import 'package:oil/features/reminders/model/reminders.dart';
import 'package:oil/features/reminders/view_model/reminders_cubit.dart';
import 'package:oil/features/reminders/view_model/reminders_state.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/sales/data/sales_repository.dart';

Reminder sampleReminder({
  String key = 'a',
  int customerId = 1,
  String name = 'خالد منصور',
  String? phone = '01012345678',
  String? plate = 'ح د ر 3306',
  DateTime? lastVisit,
  DateTime? due,
  bool ownGap = false,
  OilStatus status = OilStatus.due,
  int reminded = 0,
  DateTime? remindedAt,
}) => Reminder(
  key: key,
  customerId: customerId,
  name: name,
  phone: phone,
  plate: plate,
  lastVisit: lastVisit ?? DateTime(2026, 8, 12, 15),
  due: due ?? DateTime(2026, 12, 12, 15),
  ownGap: ownGap,
  status: status,
  reminded: reminded,
  remindedAt: remindedAt,
);

class FakeRemindersCubit extends Cubit<RemindersState>
    implements RemindersCubit {
  FakeRemindersCubit(super.initialState);

  final calls = <String>[];

  @override
  SalesRepository get repository => throw UnimplementedError();

  @override
  DateTime Function() get now => throw UnimplementedError();

  @override
  void start() => calls.add('start');

  @override
  void refreshDay() => calls.add('refreshDay');

  @override
  ReminderEntry? opened(Reminder reminder) {
    calls.add('opened ${reminder.key}');
    return null;
  }

  @override
  ReminderEntry? changedElsewhere(Reminder reminder) {
    calls.add('elsewhere ${reminder.key}');
    return null;
  }

  @override
  ReminderEntry? snoozed(Reminder reminder) {
    calls.add('snoozed ${reminder.key}');
    return null;
  }

  @override
  ReminderEntry? stopped(Reminder reminder) {
    calls.add('stopped ${reminder.key}');
    return null;
  }

  @override
  void restore(String key, ReminderEntry? previous) =>
      calls.add('restore $key');

  void push(RemindersState state) => emit(state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
