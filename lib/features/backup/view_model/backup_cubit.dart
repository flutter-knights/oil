import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';

import '../../../core/error/failures.dart';
import '../data/backup_repository.dart';
import '../model/backup_copy.dart';
import 'backup_state.dart';

class BackupCubit extends HydratedCubit<BackupState> {
  static const quiet = Duration(seconds: 30);

  final BackupRepository repository;
  final DateTime Function() now;
  final Duration debounce;
  StreamSubscription<Either<Failure, Unit>>? _changes;
  StreamSubscription<Either<Failure, bool>>? _online;
  Timer? _settle;
  int _changeCount = 0;
  bool _away = false;

  BackupCubit({
    required this.repository,
    this.now = DateTime.now,
    this.debounce = quiet,
  }) : super(BackupState(today: _dateOf(now())));

  @override
  String get storagePrefix => 'BackupCubit';

  void start() {
    final previous = _changes;
    _changes = repository.watchChanges().listen((_) {
      if (isClosed) return;
      _changeCount++;
      if (!state.pending) emit(state.copyWith(pending: true));
      if (state.linked) _backUpOnceSettled();
    });
    previous?.cancel();
    if (state.linked && !state.pending) {
      _readLatest();
    } else {
      _backUpIfDue();
    }
  }

  void appResumed() {
    _away = false;
    final today = _dateOf(now());
    if (today != state.today) emit(state.copyWith(today: today));
    _backUpIfDue();
  }

  void appPaused() {
    _away = true;
    _backUpIfDue();
  }

  Future<void> backUp() async {
    if (state.isBusy) return;
    if (state.linked) return _upload(interactive: true);
    emit(state.copyWith(status: BackupStatus.checking));
    final result = await repository.copies();
    if (isClosed) return;
    final next = result.fold(
      _ended,
      (copies) => copies.isEmpty
          ? null
          : state.copyWith(status: BackupStatus.found, copies: copies),
    );
    if (next == null) return _upload(interactive: true);
    emit(next);
  }

  Future<void> backUpOver() async {
    if (state.status != BackupStatus.found) return;
    return _upload(interactive: true);
  }

  void restoreInstead() {
    if (state.status != BackupStatus.found) return;
    emit(state.copyWith(status: BackupStatus.choosing, copies: state.copies));
  }

  Future<void> chooseCopy() async {
    if (state.isBusy) return;
    emit(state.copyWith(status: BackupStatus.listing));
    final result = await repository.copies();
    if (isClosed) return;
    emit(
      result.fold(
        _ended,
        (copies) =>
            state.copyWith(status: BackupStatus.choosing, copies: copies),
      ),
    );
  }

  Future<void> restore(BackupCopy copy) async {
    if (state.status != BackupStatus.choosing) return;
    emit(state.copyWith(status: BackupStatus.restoring));
    final result = await repository.restore(copy);
    if (isClosed) return;
    emit(
      result.fold(
        _ended,
        (_) => state.copyWith(
          linked: true,
          health: BackupHealth.ok,
          status: BackupStatus.restored,
        ),
      ),
    );
    if (state.status == BackupStatus.restored && state.pending) {
      _backUpOnceSettled();
    }
  }

  void cancelRestore() {
    if (state.status != BackupStatus.found &&
        state.status != BackupStatus.choosing) {
      return;
    }
    emit(state.copyWith(status: BackupStatus.idle));
  }

  void _backUpIfDue() {
    if (state.isDue) _upload(interactive: false);
  }

  Future<void> _upload({required bool interactive}) async {
    final changes = _changeCount;
    emit(
      state.copyWith(
        linked: true,
        status: interactive
            ? BackupStatus.backingUp
            : BackupStatus.autoBackingUp,
      ),
    );
    final result = await repository.backUp(interactive: interactive);
    if (isClosed) return;
    result.fold(
      (failure) {
        final health = switch (failure) {
          CancelledFailure() => null,
          UnauthorizedFailure() when interactive => null,
          NetworkFailure() || TimeoutFailure() => BackupHealth.offline,
          _ => BackupHealth.failed,
        };
        if (health == BackupHealth.offline) _waitForNetwork();
        emit(_ended(failure, tapped: interactive, health: health));
      },
      (copy) {
        _online?.cancel();
        _online = null;
        emit(
          state.copyWith(
            lastBackupAt: copy.createdAt,
            pending: _changeCount != changes,
            health: BackupHealth.ok,
            status: interactive ? BackupStatus.backedUp : BackupStatus.idle,
          ),
        );
        if (_away) _backUpIfDue();
      },
    );
  }

  void _backUpOnceSettled() {
    _settle?.cancel();
    _settle = Timer(
      debounce,
      () => state.isBusy ? _backUpOnceSettled() : _backUpIfDue(),
    );
  }

  void _waitForNetwork() {
    _online ??= repository.watchOnline().listen((result) {
      if (isClosed) return;
      if (result.getOrElse(() => false)) _backUpIfDue();
    });
  }

  Future<void> _readLatest() async {
    final result = await repository.latest();
    if (isClosed) return;
    final at = result.fold((_) => null, (copy) => copy?.createdAt);
    final last = state.lastBackupAt;
    if (at == null || (last != null && !at.isAfter(last))) return;
    emit(state.copyWith(lastBackupAt: at));
  }

  BackupState _ended(
    Failure failure, {
    bool tapped = true,
    BackupHealth? health,
  }) => tapped && failure is! CancelledFailure
      ? state.copyWith(
          health: health,
          status: BackupStatus.failed,
          failure: failure,
        )
      : state.copyWith(health: health, status: BackupStatus.idle);

  static DateTime _dateOf(DateTime clock) =>
      DateTime(clock.year, clock.month, clock.day);

  @override
  BackupState? fromJson(Map<String, dynamic> json) {
    final at = json['lastBackupAt'];
    final linked = json['linked'];
    final pending = json['pending'];
    if (at is! String? || linked is! bool || pending is! bool) return null;
    return BackupState(
      today: _dateOf(now()),
      lastBackupAt: at == null ? null : DateTime.tryParse(at)?.toLocal(),
      linked: linked,
      pending: pending,
      health:
          BackupHealth.values.asNameMap()[json['health']] ?? BackupHealth.ok,
    );
  }

  @override
  Map<String, dynamic>? toJson(BackupState state) => {
    'lastBackupAt': state.lastBackupAt?.toUtc().toIso8601String(),
    'linked': state.linked,
    'pending': state.pending,
    'health': state.health.name,
  };

  @override
  Future<void> close() async {
    _settle?.cancel();
    await _changes?.cancel();
    await _online?.cancel();
    return super.close();
  }
}
