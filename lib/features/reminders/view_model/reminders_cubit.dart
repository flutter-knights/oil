import 'dart:async';

import 'package:hydrated_bloc/hydrated_bloc.dart';

import '../../../core/utils/day_clock.dart';
import '../../products/model/oil_change.dart';
import '../../sales/data/sales_repository.dart';
import '../../sales/model/oil_sale.dart';
import '../model/reminder_entry.dart';
import '../model/reminders.dart';
import 'reminders_state.dart';

const _startedDaysBack = 30;
const _readMonths = 12;
const _keptMonths = 18;
const snoozeDays = 14;

class RemindersCubit extends HydratedCubit<RemindersState> {
  final SalesRepository repository;
  final DateTime Function() now;
  StreamSubscription<void>? _subscription;
  List<OilSale> _sales = const [];

  RemindersCubit({required this.repository, this.now = DateTime.now})
    : super(RemindersState(today: dateOnly(now())));

  @override
  String get storagePrefix => 'RemindersCubit';

  void start() {
    final today = dateOnly(now());
    final oldest = addMonths(today, -_keptMonths);
    emit(
      state.copyWith(
        today: today,
        startedOn:
            state.startedOn ??
            DateTime(today.year, today.month, today.day - _startedDaysBack),
        log: {
          for (final entry in state.log.entries)
            if (!entry.value.visitAt.isBefore(oldest)) entry.key: entry.value,
        },
      ),
    );
    _watch();
  }

  void refreshDay() {
    final today = dateOnly(now());
    if (today == state.today) return;
    emit(
      state.copyWith(
        today: today,
        reminders: _build(today: today),
      ),
    );
    _watch();
  }

  ReminderEntry? opened(Reminder reminder) => _change(
    reminder,
    (entry) => entry.copyWith(count: entry.count + 1, openedAt: now()),
  );

  ReminderEntry? changedElsewhere(Reminder reminder) =>
      _change(reminder, (entry) => entry.copyWith(clockFrom: state.today));

  ReminderEntry? snoozed(Reminder reminder) => _change(
    reminder,
    (entry) => entry.copyWith(
      snoozeUntil: DateTime(
        state.today.year,
        state.today.month,
        state.today.day + snoozeDays,
      ),
    ),
  );

  ReminderEntry? stopped(Reminder reminder) =>
      _change(reminder, (entry) => entry.copyWith(stopped: true));

  void restore(String key, ReminderEntry? previous) {
    final log = {...state.log};
    if (previous == null) {
      log.remove(key);
    } else {
      log[key] = previous;
    }
    _emitLog(log);
  }

  ReminderEntry? _change(
    Reminder reminder,
    ReminderEntry Function(ReminderEntry entry) change,
  ) {
    final stored = state.log[reminder.key];
    final previous = stored?.visitAt == reminder.lastVisit ? stored : null;
    _emitLog({
      ...state.log,
      reminder.key: change(
        previous ?? ReminderEntry(visitAt: reminder.lastVisit),
      ),
    });
    return previous;
  }

  void _emitLog(Map<String, ReminderEntry> log) => emit(
    state.copyWith(
      log: log,
      reminders: _build(log: log),
    ),
  );

  void _watch() {
    _subscription?.cancel();
    _subscription = repository
        .watchOilSales(addMonths(state.today, -_readMonths))
        .listen((result) {
          if (isClosed) return;
          result.fold(
            (failure) => emit(state.copyWith(failure: () => failure)),
            (sales) {
              _sales = sales;
              emit(state.copyWith(failure: () => null, reminders: _build()));
            },
          );
        });
  }

  Reminders _build({Map<String, ReminderEntry>? log, DateTime? today}) =>
      buildReminders(
        sales: _sales,
        log: log ?? state.log,
        today: today ?? state.today,
        startedOn: state.startedOn ?? state.today,
      );

  @override
  RemindersState? fromJson(Map<String, dynamic> json) {
    final started = json['startedOn'];
    final stored = json['log'];
    return RemindersState(
      today: dateOnly(now()),
      startedOn: started is String ? DateTime.tryParse(started) : null,
      log: {
        if (stored is Map)
          for (final entry in stored.entries)
            if (entry.key is String &&
                ReminderEntry.fromJson(entry.value) != null)
              entry.key as String: ReminderEntry.fromJson(entry.value)!,
      },
    );
  }

  @override
  Map<String, dynamic>? toJson(RemindersState state) => {
    'startedOn': state.startedOn?.toIso8601String(),
    'log': {
      for (final entry in state.log.entries) entry.key: entry.value.toJson(),
    },
  };

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
