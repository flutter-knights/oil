import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/reminders/model/reminder_entry.dart';
import 'package:oil/features/reminders/model/reminders.dart';
import 'package:oil/features/reminders/view_model/reminders_cubit.dart';
import 'package:oil/features/sales/model/oil_sale.dart';

import '../../../support/hydrated_storage_stub.dart';
import '../../../support/sales.dart';

final _visit = OilSale(
  customerId: 1,
  customerName: 'خالد منصور',
  phone: '01012345678',
  plate: 'ج ر 3306',
  at: DateTime(2026, 6, 12, 15),
  grade: '5W-30',
);

void main() {
  late MockSalesRepository repository;
  late StreamController<Either<Failure, List<OilSale>>> sales;
  late DateTime clock;
  late List<DateTime> asked;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    installHydratedStorageStub();
    repository = MockSalesRepository();
    sales = StreamController.broadcast();
    addTearDown(sales.close);
    clock = DateTime(2026, 12, 12, 10);
    asked = [];
    when(() => repository.watchOilSales(any())).thenAnswer((call) {
      asked.add(call.positionalArguments.single as DateTime);
      return sales.stream;
    });
  });

  RemindersCubit cubit() {
    final made = RemindersCubit(repository: repository, now: () => clock);
    addTearDown(made.close);
    return made;
  }

  Future<RemindersCubit> started([List<OilSale>? visits]) async {
    final made = cubit()..start();
    sales.add(Right(visits ?? [_visit]));
    await pumpEventQueue();
    return made;
  }

  test('starts loading, with the start day thirty days back', () {
    final made = cubit()..start();

    expect(made.state.reminders, isNull);
    expect(made.state.startedOn, DateTime(2026, 11, 12));
    expect(made.state.today, DateTime(2026, 12, 12));
  });

  test('reads the visits of the last twelve months', () async {
    await started();

    expect(asked, [DateTime(2025, 12, 12)]);
  });

  test('lists who is due once the visits arrive', () async {
    final made = await started([_visit]);

    expect(made.state.reminders!.due.single.name, 'خالد منصور');
    expect(made.state.reminders!.due.single.status, OilStatus.due);
  });

  test('a start day the seller already has is kept', () async {
    installHydratedStorageStub({
      'RemindersCubit': {'startedOn': '2026-06-01T00:00:00.000', 'log': {}},
    });

    final made = cubit()..start();

    expect(made.state.startedOn, DateTime(2026, 6));
  });

  test(
    'a failed read shows the failure and clears it on the next data',
    () async {
      final made = cubit()..start();

      sales.add(const Left(DatabaseFailure('x')));
      await pumpEventQueue();
      expect(made.state.failure, const DatabaseFailure('x'));

      sales.add(Right([_visit]));
      await pumpEventQueue();
      expect(made.state.failure, isNull);
      expect(made.state.reminders, isNotNull);
    },
  );

  group('what the seller does', () {
    late RemindersCubit made;
    late Reminder reminder;

    setUp(() async {
      made = await started();
      reminder = made.state.reminders!.due.single;
    });

    test('opening WhatsApp logs it and moves the row to «اتفكّروا قريب»', () {
      final previous = made.opened(reminder);

      expect(previous, isNull);
      expect(made.state.reminders!.due, isEmpty);
      final recent = made.state.reminders!.recent.single;
      expect(recent.reminded, 1);
      expect(recent.remindedAt, DateTime(2026, 12, 12, 10));
    });

    test('opening it again counts a second reminder and then hides it', () {
      made.opened(reminder);
      clock = DateTime(2026, 12, 30, 10);
      made.refreshDay();
      final again = made.state.reminders!.due.single;
      expect(again.isSecond, isTrue);

      made.opened(again);

      expect(made.state.reminders!.due, isEmpty);
      expect(made.state.reminders!.recent, isEmpty);
    });

    test('«تراجع» puts the row back as it was', () {
      final previous = made.opened(reminder);

      made.restore(reminder.key, previous);

      expect(made.state.reminders!.due, [reminder]);
      expect(made.state.log, isEmpty);
    });

    test('changed elsewhere restarts the clock from today', () {
      made.changedElsewhere(reminder);

      expect(made.state.reminders!.due, isEmpty);
      expect(made.state.log[reminder.key]!.clockFrom, DateTime(2026, 12, 12));
    });

    test('snoozing hides it for two weeks', () {
      made.snoozed(reminder);

      expect(made.state.reminders!.due, isEmpty);
      expect(made.state.log[reminder.key]!.snoozeUntil, DateTime(2026, 12, 26));
      clock = DateTime(2026, 12, 26, 9);
      made.refreshDay();
      expect(made.state.reminders!.due, hasLength(1));
    });

    test('stopping hides the car', () {
      made.stopped(reminder);

      expect(made.state.reminders!.due, isEmpty);
      expect(made.state.log[reminder.key]!.stopped, isTrue);
    });

    test('«تراجع» of a second action restores the first one', () {
      made.opened(reminder);
      final second = made.stopped(reminder);

      made.restore(reminder.key, second);

      expect(made.state.log[reminder.key]!.stopped, isFalse);
      expect(made.state.log[reminder.key]!.count, 1);
    });
  });

  test('a new day reads again and moves the statuses', () async {
    final made = await started();
    expect(made.state.reminders!.due.single.status, OilStatus.due);

    clock = DateTime(2026, 12, 20, 9);
    made.refreshDay();
    sales.add(Right([_visit]));
    await pumpEventQueue();

    expect(made.state.today, DateTime(2026, 12, 20));
    expect(made.state.reminders!.due.single.status, OilStatus.late);
    expect(asked, hasLength(2));
  });

  test('the same day does not read again', () async {
    final made = await started();

    made.refreshDay();

    expect(asked, hasLength(1));
  });

  test('keeps its start day and log across a restart, not its rows', () async {
    final first = await started();
    first.stopped(first.state.reminders!.due.single);
    final key = first.state.log.keys.single;

    final second = cubit();

    expect(second.state.startedOn, first.state.startedOn);
    expect(second.state.log.keys, [key]);
    expect(second.state.log[key]!.stopped, isTrue);
    expect(second.state.reminders, isNull);
  });

  test('forgets the log of a visit older than eighteen months', () async {
    installHydratedStorageStub({
      'RemindersCubit': {
        'startedOn': '2026-06-01T00:00:00.000',
        'log': {
          'old|': ReminderEntry(
            visitAt: DateTime(2025, 1, 1),
            stopped: true,
          ).toJson(),
          'new|': ReminderEntry(
            visitAt: DateTime(2026, 6, 12),
            stopped: true,
          ).toJson(),
        },
      },
    });

    final made = cubit()..start();

    expect(made.state.log.keys, ['new|']);
  });

  test('a broken stored entry is skipped, not fatal', () {
    installHydratedStorageStub({
      'RemindersCubit': {
        'startedOn': 'not a date',
        'log': {
          'x|': 5,
          'y|': {'visitAt': 'bad'},
        },
      },
    });

    final made = cubit();

    expect(made.state.log, isEmpty);
    expect(made.state.startedOn, isNull);
  });

  test('closing stops listening', () async {
    final made = await started();

    await made.close();
    sales.add(const Right([]));
    await pumpEventQueue();

    expect(made.isClosed, isTrue);
  });
}
