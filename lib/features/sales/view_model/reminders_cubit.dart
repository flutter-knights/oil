import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/day_clock.dart';
import '../data/sales_repository.dart';
import '../model/reminder.dart';
import 'reminders_state.dart';

class RemindersCubit extends Cubit<RemindersState> {
  final SalesRepository repository;
  final DateTime Function() now;
  StreamSubscription<Either<Failure, List<Reminder>>>? _subscription;

  RemindersCubit({required this.repository, this.now = DateTime.now})
    : super(RemindersState(today: dateOnly(now())));

  void watch() {
    final previous = _subscription;
    emit(RemindersState(today: dateOnly(now()), sending: state.sending));
    _subscription = repository.watchReminders().listen((result) {
      if (isClosed) return;
      result.fold(
        (failure) => emit(
          RemindersState(
            all: state.all,
            today: state.today,
            failure: failure,
            sending: state.sending,
          ),
        ),
        (all) => emit(
          RemindersState(all: all, today: state.today, sending: state.sending),
        ),
      );
    });
    previous?.cancel();
  }

  void refreshDay() {
    final today = dateOnly(now());
    if (today != state.today) emit(state.copyWith(today: today));
  }

  bool beginSend(int saleId) {
    if (state.sending.contains(saleId)) return false;
    emit(state.copyWith(sending: {...state.sending, saleId}));
    return true;
  }

  void endSend(int saleId) {
    if (isClosed) return;
    emit(state.copyWith(sending: {...state.sending}..remove(saleId)));
  }

  Future<Failure?> markSent(Reminder reminder) =>
      _write(repository.setSentAt(reminder.saleId, now()));

  Future<Failure?> unmarkSent(Reminder reminder) =>
      _write(repository.setSentAt(reminder.saleId, null));

  Future<Failure?> remove(Reminder reminder) =>
      _write(repository.setReminder(reminder.saleId, null));

  Future<Failure?> restore(Reminder reminder) =>
      _write(repository.setReminder(reminder.saleId, reminder.remindOn));

  Future<Failure?> _write(Future<Either<Failure, Unit>> write) async =>
      (await write).fold((failure) => failure, (_) => null);

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
