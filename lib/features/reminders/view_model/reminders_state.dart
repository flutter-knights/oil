import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../model/reminder_entry.dart';
import '../model/reminders.dart';

class RemindersState extends Equatable {
  final DateTime today;
  final DateTime? startedOn;
  final Map<String, ReminderEntry> log;
  final Reminders? reminders;
  final Failure? failure;

  const RemindersState({
    required this.today,
    this.startedOn,
    this.log = const {},
    this.reminders,
    this.failure,
  });

  RemindersState copyWith({
    DateTime? today,
    DateTime? startedOn,
    Map<String, ReminderEntry>? log,
    Reminders? reminders,
    Failure? Function()? failure,
  }) => RemindersState(
    today: today ?? this.today,
    startedOn: startedOn ?? this.startedOn,
    log: log ?? this.log,
    reminders: reminders ?? this.reminders,
    failure: failure == null ? this.failure : failure(),
  );

  @override
  List<Object?> get props => [today, startedOn, log, reminders, failure];
}
