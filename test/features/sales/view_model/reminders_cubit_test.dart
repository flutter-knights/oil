import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/sales/model/reminder.dart';
import 'package:oil/features/sales/view_model/reminders_cubit.dart';
import 'package:oil/features/sales/view_model/reminders_state.dart';

import '../../../support/sales.dart';

void main() {
  late MockSalesRepository repository;
  late StreamController<Either<Failure, List<Reminder>>> stream;
  late DateTime clock;
  late RemindersCubit cubit;

  setUpAll(() {
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(OilKind.engine);
    registerFallbackValue(sampleReminderDraft());
  });

  setUp(() {
    repository = MockSalesRepository();
    stream = StreamController.broadcast();
    clock = DateTime(2026, 7, 10, 15, 30);
    when(
      () => repository.watchReminders(sentSince: any(named: 'sentSince')),
    ).thenAnswer((_) => stream.stream);
    stubReminderWrites(repository);
    cubit = RemindersCubit(repository: repository, now: () => clock);
  });

  tearDown(() async {
    await cubit.close();
    await stream.close();
  });

  Reminder reminder(
    int id,
    int daysFromToday, {
    String? phone = '01012345678',
  }) => sampleReminder(
    id: id,
    saleId: id,
    phone: phone,
    remindOn: DateTime(2026, 7, 10 + daysFromToday),
  );

  Future<void> deliver(List<Reminder> all) async {
    stream.add(Right(all));
    await Future<void>.delayed(Duration.zero);
  }

  List<int> ids(List<Reminder> list) => [for (final r in list) r.id];

  group('state', () {
    test('starts on today with nothing loaded', () {
      expect(cubit.state.today, DateTime(2026, 7, 10));
      expect(cubit.state.all, isNull);
      expect(cubit.state.failure, isNull);
      expect(cubit.state.due, isEmpty);
    });

    test('watch holds what the stream delivers', () async {
      final all = [reminder(1, 0)];
      cubit.watch();

      await deliver(all);

      expect(cubit.state.all, all);
      expect(cubit.state.failure, isNull);
    });
  });

  group('the window', () {
    test('today plus three is in and today plus four is out', () async {
      cubit.watch();

      await deliver([reminder(1, 3), reminder(2, 4)]);

      expect(ids(cubit.state.due), [1]);
    });

    test('a reminder past its day stays until it is sent or dropped', () async {
      cubit.watch();

      await deliver([reminder(2, -60), reminder(1, -1)]);

      expect(ids(cubit.state.due), [2, 1]);
    });

    test('the day counts by calendar, whatever the time of day', () async {
      clock = DateTime(2026, 7, 10, 23, 59);
      cubit = RemindersCubit(repository: repository, now: () => clock)..watch();

      await deliver([
        sampleReminder(id: 1, remindOn: DateTime(2026, 7, 13, 23, 59)),
        sampleReminder(id: 2, remindOn: DateTime(2026, 7, 14)),
      ]);

      expect(ids(cubit.state.due), [1]);
    });
  });

  group('notified', () {
    test('watch streams the sent ones from a week back', () async {
      cubit.watch();

      verify(
        () => repository.watchReminders(sentSince: DateTime(2026, 7, 3)),
      ).called(1);
    });

    test(
      'a sent reminder leaves due and stays notified for seven days',
      () async {
        cubit.watch();
        Reminder sent(int id, int daysAgo) => sampleReminder(
          id: id,
          phone: '01012345678',
          remindOn: DateTime(2026, 7, 9),
          sentAt: DateTime(2026, 7, 10 - daysAgo, 18),
        );

        await deliver([sent(1, 0), sent(2, 6), sent(3, 7), reminder(4, 0)]);

        expect(ids(cubit.state.due), [4]);
        expect(ids(cubit.state.sendable), [4]);
        expect(ids(cubit.state.notified), [1, 2]);
      },
    );
  });

  group('order and groups', () {
    test('each group keeps the stream’s order, the oldest due first', () async {
      cubit.watch();

      await deliver([
        reminder(3, -3, phone: null),
        reminder(5, -2),
        reminder(4, 0),
        reminder(2, 1),
        reminder(1, 2, phone: null),
      ]);

      expect(ids(cubit.state.due), [3, 5, 4, 2, 1]);
      expect(ids(cubit.state.sendable), [5, 4, 2]);
      expect(ids(cubit.state.noPhone), [3, 1]);
    });

    test('rows outside the window are in neither group', () async {
      cubit.watch();

      await deliver([reminder(1, 10), reminder(2, 10, phone: null)]);

      expect(cubit.state.sendable, isEmpty);
      expect(cubit.state.noPhone, isEmpty);
    });
  });

  group('refreshDay', () {
    test('after midnight the window moves with the day', () async {
      cubit.watch();
      await deliver([reminder(1, 3), reminder(2, 4)]);
      expect(ids(cubit.state.due), [1]);

      clock = DateTime(2026, 7, 11, 0, 5);
      cubit.refreshDay();

      expect(cubit.state.today, DateTime(2026, 7, 11));
      expect(ids(cubit.state.due), [1, 2]);
    });

    test('the same day emits nothing', () async {
      cubit.watch();
      await deliver([reminder(1, 0)]);
      final emitted = <RemindersState>[];
      final subscription = cubit.stream.listen(emitted.add);

      clock = DateTime(2026, 7, 10, 22);
      cubit.refreshDay();
      await Future<void>.delayed(Duration.zero);
      await subscription.cancel();

      expect(emitted, isEmpty);
    });

    test('a held failure survives a new day', () async {
      cubit.watch();
      stream.add(const Left(DatabaseFailure('x')));
      await Future<void>.delayed(Duration.zero);

      clock = DateTime(2026, 7, 11);
      cubit.refreshDay();

      expect(cubit.state.failure, isA<DatabaseFailure>());
    });
  });

  group('failure', () {
    test('a failed stream shows the failure', () async {
      cubit.watch();

      stream.add(const Left(DatabaseFailure('x')));
      await Future<void>.delayed(Duration.zero);

      expect(cubit.state.failure, isA<DatabaseFailure>());
    });

    test('later data clears it', () async {
      cubit.watch();
      stream.add(const Left(DatabaseFailure('x')));
      await Future<void>.delayed(Duration.zero);

      await deliver([reminder(1, 0)]);

      expect(cubit.state.failure, isNull);
      expect(ids(cubit.state.due), [1]);
    });

    test('watch again retries from a clean state', () async {
      cubit.watch();
      stream.add(const Left(DatabaseFailure('x')));
      await Future<void>.delayed(Duration.zero);

      cubit.watch();

      expect(cubit.state.failure, isNull);
      expect(cubit.state.all, isNull);
      verify(
        () => repository.watchReminders(sentSince: any(named: 'sentSince')),
      ).called(2);
    });

    test('close cancels the subscription', () async {
      cubit.watch();
      expect(stream.hasListener, isTrue);

      await cubit.close();

      expect(stream.hasListener, isFalse);
    });
  });

  group('writes', () {
    final sample = sampleReminder(
      id: 3,
      saleId: 7,
      kind: OilKind.gearbox,
      sentAt: DateTime(2026, 7, 9, 18),
    );
    final own = sampleReminder(
      id: 4,
      saleId: null,
      sentAt: DateTime(2026, 7, 9, 18),
    );

    test('markSent and unmarkSent write by reminder id', () async {
      expect(await cubit.markSent(sample), isNull);
      expect(await cubit.unmarkSent(sample), isNull);

      verify(() => repository.setSentAt(3, clock)).called(1);
      verify(() => repository.setSentAt(3, null)).called(1);
    });

    test('remove deletes by id', () async {
      expect(await cubit.remove(sample), isNull);
      expect(await cubit.remove(own), isNull);

      verify(() => repository.deleteReminder(3)).called(1);
      verify(() => repository.deleteReminder(4)).called(1);
    });

    test(
      'restore puts a sale-backed reminder back through setReminder with its '
      'kind and its sent day',
      () async {
        expect(await cubit.restore(sample), isNull);

        verify(
          () => repository.setReminder(
            7,
            OilKind.gearbox,
            sample.remindOn,
            sentAt: sample.sentAt,
          ),
        ).called(1);
        verifyNever(() => repository.addReminder(any()));
      },
    );

    test('restore re-adds an own-oil reminder from its draft', () async {
      expect(await cubit.restore(own), isNull);

      verify(() => repository.addReminder(own.draft)).called(1);
      expect(own.draft.sentAt, own.sentAt);
      verifyNever(() => repository.setReminder(any(), any(), any()));
    });

    test('a failed write answers its failure', () async {
      const failure = DatabaseFailure('x');
      stubReminderWrites(repository, const Left(failure));

      expect(await cubit.markSent(sample), failure);
      expect(await cubit.unmarkSent(sample), failure);
      expect(await cubit.remove(sample), failure);
      expect(await cubit.restore(sample), failure);
      expect(await cubit.restore(own), failure);
    });
  });

  group('one send at a time', () {
    test(
      'beginSend refuses the same id twice and accepts another reminder of the same sale',
      () {
        final engine = sampleReminder(id: 1, saleId: 7);
        final gearbox = sampleReminder(id: 2, saleId: 7, kind: OilKind.gearbox);

        expect(cubit.beginSend(engine.id), isTrue);
        expect(cubit.beginSend(engine.id), isFalse);
        expect(cubit.beginSend(gearbox.id), isTrue);
        expect(cubit.state.sending, {1, 2});
      },
    );

    test('a second begin for the same sale is refused until it ends', () {
      expect(cubit.beginSend(7), isTrue);
      expect(cubit.state.sending, {7});
      expect(cubit.beginSend(7), isFalse);
      expect(cubit.beginSend(8), isTrue);
      expect(cubit.state.sending, {7, 8});

      cubit.endSend(7);

      expect(cubit.state.sending, {8});
      expect(cubit.beginSend(7), isTrue);
    });

    test('a send that outlives the cubit ends without emitting', () async {
      cubit.beginSend(7);
      await cubit.close();

      expect(() => cubit.endSend(7), returnsNormally);
    });

    test('a stream emission keeps the sends in flight', () async {
      cubit.watch();
      cubit.beginSend(7);

      await deliver([reminder(1, 0)]);

      expect(cubit.state.sending, {7});
    });
  });
}
