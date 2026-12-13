import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../model/reminder.dart';

enum ReminderStatus { editing, inProgress, saved, failed }

final class ReminderState extends Equatable {
  final ReminderTarget? target;
  final ReminderPick pick;
  final String phone;
  final ReminderStatus status;
  final Failure? failure;

  const ReminderState({
    this.target,
    this.pick = const ReminderPick(on: true),
    this.phone = '',
    this.status = ReminderStatus.editing,
    this.failure,
  });

  ReminderSpan? get activeSpan => switch (target) {
    final target? => pick.activeSpan(target.oilGrade, kind: target.kind),
    null => null,
  };

  DateTime? get remindOn => switch (target) {
    final target? => pick.remindOn(
      target.changedOn,
      target.oilGrade,
      kind: target.kind,
    ),
    null => null,
  };

  bool get needsPhone => target?.hasPhone == false;

  bool get isBusy => switch (status) {
    ReminderStatus.inProgress || ReminderStatus.saved => true,
    ReminderStatus.editing || ReminderStatus.failed => false,
  };

  ReminderState copyWith({
    ReminderPick? pick,
    String? phone,
    ReminderStatus? status,
    Failure? Function()? failure,
  }) {
    return ReminderState(
      target: target,
      pick: pick ?? this.pick,
      phone: phone ?? this.phone,
      status: status ?? this.status,
      failure: failure == null ? this.failure : failure(),
    );
  }

  @override
  List<Object?> get props => [target, pick, phone, status, failure];
}
