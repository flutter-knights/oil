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
    emit(
      state.copyWith(
        all: () => null,
        today: dateOnly(now()),
        failure: () => null,
      ),
    );
    final today = dateOnly(now());
    _subscription = repository
        .watchReminders(
          sentSince: DateTime(
            today.year,
            today.month,
            today.day - notifiedDays,
          ),
        )
        .listen((result) {
          if (isClosed) return;
          emit(
            result.fold(
              (failure) => state.copyWith(failure: () => failure),
              (all) => state.copyWith(all: () => all, failure: () => null),
            ),
          );
        });
    previous?.cancel();
  }

  void refreshDay() {
    final today = dateOnly(now());
    if (today != state.today) emit(state.copyWith(today: today));
  }

  bool beginSend(int reminderId) {
    if (state.sending.contains(reminderId)) return false;
    emit(state.copyWith(sending: {...state.sending, reminderId}));
    return true;
  }

  void endSend(int reminderId) {
    if (isClosed) return;
    emit(state.copyWith(sending: {...state.sending}..remove(reminderId)));
  }

  Future<Failure?> markSent(Reminder reminder) =>
      _write(repository.setSentAt(reminder.id, now()));

  Future<Failure?> unmarkSent(Reminder reminder) =>
      _write(repository.setSentAt(reminder.id, null));

  Future<Failure?> remove(Reminder reminder) =>
      _write(repository.deleteReminder(reminder.id));

  Future<Failure?> restore(Reminder reminder) =>
      _write(switch (reminder.saleId) {
        final saleId? => repository.setReminder(
          saleId,
          reminder.kind,
          reminder.remindOn,
          sentAt: reminder.sentAt,
        ),
        null => repository.addReminder(reminder.draft),
      });

  Future<Failure?> _write(Future<Either<Failure, Object>> write) async =>
      (await write).fold((failure) => failure, (_) => null);

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
