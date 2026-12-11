import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../model/reminder.dart';

const _windowDays = 3;

final class RemindersState extends Equatable {
  final List<Reminder>? all;
  final DateTime today;
  final Failure? failure;
  final Set<int> sending;

  const RemindersState({
    this.all,
    required this.today,
    this.failure,
    this.sending = const {},
  });

  List<Reminder> get due => [
    for (final reminder in all ?? const [])
      if (daysBetween(today, reminder.remindOn) <= _windowDays) reminder,
  ];

  List<Reminder> get sendable => [
    for (final reminder in due)
      if (reminder.canSend) reminder,
  ];

  List<Reminder> get noPhone => [
    for (final reminder in due)
      if (!reminder.canSend) reminder,
  ];

  RemindersState copyWith({
    List<Reminder>? Function()? all,
    DateTime? today,
    Failure? Function()? failure,
    Set<int>? sending,
  }) => RemindersState(
    all: all == null ? this.all : all(),
    today: today ?? this.today,
    failure: failure == null ? this.failure : failure(),
    sending: sending ?? this.sending,
  );

  @override
  List<Object?> get props => [all, today, failure, sending];
}
