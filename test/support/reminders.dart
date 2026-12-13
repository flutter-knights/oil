import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/reminder.dart';
import 'package:oil/features/sales/view_model/reminders_cubit.dart';
import 'package:oil/features/sales/view_model/reminders_state.dart';

import 'sales.dart';

export 'sales.dart' show sampleReminder;

final remindersToday = DateTime(2026, 7, 10);

Reminder dueReminder(
  int id, {
  String? phone = '01012345678',
  int days = 1,
  String? name,
  int? sentDaysAgo,
}) => sampleReminder(
  id: id,
  saleId: id,
  name: name ?? 'عميل $id',
  phone: phone,
  remindOn: DateTime(2026, 7, 10 + days),
  sentAt: sentDaysAgo == null ? null : DateTime(2026, 7, 10 - sentDaysAgo, 11),
);

RemindersState remindersState(
  List<Reminder> all, {
  Set<int> sending = const {},
}) => RemindersState(all: all, today: remindersToday, sending: sending);

class FakeRemindersCubit extends Cubit<RemindersState>
    implements RemindersCubit {
  FakeRemindersCubit(super.initialState);

  final calls = <String>[];

  @override
  SalesRepository get repository => throw UnimplementedError();

  @override
  DateTime Function() get now => throw UnimplementedError();

  @override
  void watch() => calls.add('watch');

  @override
  void refreshDay() => calls.add('refreshDay');

  void push(RemindersState state) => emit(state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
