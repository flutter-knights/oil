import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../model/backup_copy.dart';

enum BackupHealth { ok, offline, failed }

enum BackupStatus {
  idle,
  checking,
  backingUp,
  autoBackingUp,
  listing,
  found,
  choosing,
  restoring,
  backedUp,
  restored,
  failed,
}

final class BackupState extends Equatable {
  final DateTime today;
  final DateTime? lastBackupAt;
  final bool linked;
  final bool pending;
  final BackupHealth health;
  final BackupStatus status;
  final Failure? failure;
  final List<BackupCopy> copies;

  const BackupState({
    required this.today,
    this.lastBackupAt,
    this.linked = false,
    this.pending = false,
    this.health = BackupHealth.ok,
    this.status = BackupStatus.idle,
    this.failure,
    this.copies = const [],
  });

  bool get isUploading =>
      status == BackupStatus.backingUp || status == BackupStatus.autoBackingUp;

  bool get isDue => linked && pending && !isBusy;

  bool get isBusy => switch (status) {
    BackupStatus.idle ||
    BackupStatus.backedUp ||
    BackupStatus.restored ||
    BackupStatus.failed => false,
    _ => true,
  };

  BackupState copyWith({
    DateTime? today,
    DateTime? lastBackupAt,
    bool? linked,
    bool? pending,
    BackupHealth? health,
    BackupStatus? status,
    Failure? failure,
    List<BackupCopy>? copies,
  }) => BackupState(
    today: today ?? this.today,
    lastBackupAt: lastBackupAt ?? this.lastBackupAt,
    linked: linked ?? this.linked,
    pending: pending ?? this.pending,
    health: health ?? this.health,
    status: status ?? this.status,
    failure: failure ?? (status == null ? this.failure : null),
    copies: copies ?? (status == null ? this.copies : const []),
  );

  @override
  List<Object?> get props => [
    today,
    lastBackupAt,
    linked,
    pending,
    health,
    status,
    failure,
    copies,
  ];
}
