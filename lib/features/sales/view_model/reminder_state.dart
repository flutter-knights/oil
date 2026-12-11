import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../model/reminder.dart';

enum ReminderStatus { editing, inProgress, saved, failed }

final class ReminderState extends Equatable {
  final ReminderTarget? target;
  final bool on;
  final ReminderSpan? span;
  final DateTime? day;
  final String phone;
  final ReminderStatus status;
  final Failure? failure;

  const ReminderState({
    this.target,
    this.on = true,
    this.span,
    this.day,
    this.phone = '',
    this.status = ReminderStatus.editing,
    this.failure,
  });

  ReminderSpan? get activeSpan => day == null ? span : null;

  DateTime? get remindOn {
    final saleDay = target?.saleDay;
    if (!on || saleDay == null) return null;
    return day ?? span?.dueFrom(saleDay);
  }

  bool get changed {
    final stored = target?.remindOn;
    final next = remindOn;
    if (stored == null || next == null) return stored != next;
    return daysBetween(stored, next) != 0;
  }

  bool get needsPhone => target != null && !target!.hasPhone;

  bool get isBusy => switch (status) {
    ReminderStatus.inProgress || ReminderStatus.saved => true,
    ReminderStatus.editing || ReminderStatus.failed => false,
  };

  ReminderState copyWith({
    bool? on,
    ReminderSpan? span,
    DateTime? Function()? day,
    String? phone,
    ReminderStatus? status,
    Failure? Function()? failure,
  }) {
    return ReminderState(
      target: target,
      on: on ?? this.on,
      span: span ?? this.span,
      day: day == null ? this.day : day(),
      phone: phone ?? this.phone,
      status: status ?? this.status,
      failure: failure == null ? this.failure : failure(),
    );
  }

  @override
  List<Object?> get props => [target, on, span, day, phone, status, failure];
}
