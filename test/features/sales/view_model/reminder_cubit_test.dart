import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/products/data/products_local_data_source.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/reminder.dart';
import 'package:oil/features/sales/model/sale_line.dart';
import 'package:oil/features/sales/view_model/reminder_cubit.dart';
import 'package:oil/features/sales/view_model/reminder_state.dart';

import '../../../support/products.dart';
import '../../../support/sales.dart';

final _saleDay = DateTime(2026, 3, 10);
final _fourMonths = DateTime(2026, 7, 10);

void main() {
  late MockSalesRepository repository;
  late ReminderCubit cubit;
  late List<ReminderStatus> statuses;

  setUpAll(() {
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(OilKind.engine);
    registerFallbackValue(sampleReminderDraft());
  });

  setUp(() {
    repository = MockSalesRepository();
    cubit = ReminderCubit(repository: repository);
    statuses = [];
    cubit.stream.listen((state) => statuses.add(state.status));
    stubReminderWrites(repository);
  });

  tearDown(() => cubit.close());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  List<ReminderStatus> writes() => [
    for (final status in statuses)
      if (status != ReminderStatus.editing) status,
  ];

  group('start', () {
    test('opens on, at the grade’s months, when nothing is set', () {
      cubit.start(sampleReminderTarget(oilGrade: '5W-30'));

      expect(cubit.state.pick.on, isTrue);
      expect(cubit.state.activeSpan, ReminderSpan.sixMonths);
      expect(cubit.state.pick.day, isNull);
      expect(cubit.state.remindOn, DateTime(2026, 9, 10));
    });

    test('a grade with no rule opens on four months', () {
      cubit.start(sampleReminderTarget(oilGrade: ''));

      expect(cubit.state.activeSpan, ReminderSpan.fourMonths);
    });

    test('a stored date a chip makes preselects that chip, for each chip', () {
      for (final span in ReminderSpan.values) {
        cubit.start(sampleReminderTarget(remindOn: span.dueFrom(_saleDay)));

        expect(cubit.state.pick.on, isTrue, reason: '$span');
        expect(cubit.state.activeSpan, span, reason: '$span');
        expect(cubit.state.pick.day, isNull, reason: '$span');
        expect(cubit.state.remindOn, span.dueFrom(_saleDay), reason: '$span');
      }
    });

    test('a stored date no chip makes becomes the picked day', () {
      final picked = DateTime(2026, 5, 1);

      cubit.start(sampleReminderTarget(remindOn: picked));

      expect(cubit.state.pick.on, isTrue);
      expect(cubit.state.activeSpan, isNull);
      expect(cubit.state.pick.day, picked);
      expect(cubit.state.remindOn, picked);
    });

    test('an own-oil gearbox target starts at a year', () {
      cubit.start(
        sampleReminderTarget(
          saleId: null,
          reminderId: 5,
          kind: OilKind.gearbox,
          oilGrade: '',
        ),
      );

      expect(cubit.state.activeSpan, ReminderSpan.year);
      expect(cubit.state.remindOn, DateTime(2027, 3, 10));
    });

    test('a phone-less customer asks for a number, one with a phone not', () {
      cubit.start(sampleReminderTarget(hasPhone: false));
      expect(cubit.state.needsPhone, isTrue);

      cubit.start(sampleReminderTarget());
      expect(cubit.state.needsPhone, isFalse);
    });
  });

  test('the switch, a span and a day move the pick', () {
    cubit
      ..start(sampleReminderTarget(remindOn: DateTime(2026, 5, 1)))
      ..spanPicked(ReminderSpan.twoMonths)
      ..dayPicked(DateTime(2026, 8, 2, 14, 30))
      ..toggled(false);

    expect(
      cubit.state.pick,
      ReminderPick(span: ReminderSpan.twoMonths, day: DateTime(2026, 8, 2)),
    );
    expect(cubit.state.remindOn, isNull);
  });

  group('save', () {
    test('writes the chosen date for the sale and saves', () async {
      cubit.start(sampleReminderTarget(oilGrade: '5W-30'));
      cubit.spanPicked(ReminderSpan.fourMonths);

      await cubit.save();
      await settle();

      verify(
        () => repository.setReminder(1078, OilKind.engine, _fourMonths),
      ).called(1);
      expect(writes(), [ReminderStatus.inProgress, ReminderStatus.saved]);
    });

    test('save passes the target’s kind', () async {
      cubit.start(
        sampleReminderTarget(kind: OilKind.gearbox, oilGrade: '80W-90'),
      );

      await cubit.save();

      verify(
        () => repository.setReminder(1078, OilKind.gearbox, any(), phone: null),
      ).called(1);
    });

    test('an own-oil target saves through rescheduleReminder', () async {
      cubit.start(
        sampleReminderTarget(saleId: null, reminderId: 5, hasPhone: false),
      );
      cubit.spanPicked(ReminderSpan.fourMonths);
      cubit.phoneChanged('01012345678');

      await cubit.save();
      await settle();

      verify(
        () =>
            repository.rescheduleReminder(5, _fourMonths, phone: '01012345678'),
      ).called(1);
      verifyNever(
        () => repository.setReminder(
          any(),
          any(),
          any(),
          phone: any(named: 'phone'),
        ),
      );
      expect(writes(), [ReminderStatus.inProgress, ReminderStatus.saved]);
    });

    test('a picked day is what is written', () async {
      cubit.start(sampleReminderTarget());
      cubit.dayPicked(DateTime(2026, 8, 2));

      await cubit.save();

      verify(
        () =>
            repository.setReminder(1078, OilKind.engine, DateTime(2026, 8, 2)),
      ).called(1);
    });

    test('the switch off saves null, which drops the reminder', () async {
      cubit.start(sampleReminderTarget(remindOn: _fourMonths));
      cubit.toggled(false);

      await cubit.save();

      verify(
        () => repository.setReminder(1078, OilKind.engine, null),
      ).called(1);
    });

    test('a typed phone goes with the reminder', () async {
      cubit.start(sampleReminderTarget(hasPhone: false));
      cubit.phoneChanged(' 01012345678 ');

      await cubit.save();

      verify(
        () => repository.setReminder(
          1078,
          OilKind.engine,
          _fourMonths,
          phone: ' 01012345678 ',
        ),
      ).called(1);
    });

    test('a customer who has a phone keeps it whatever is typed', () async {
      cubit.start(sampleReminderTarget());
      cubit.phoneChanged('01099999999');

      await cubit.save();

      verify(
        () => repository.setReminder(1078, OilKind.engine, _fourMonths),
      ).called(1);
    });

    test('a failed write emits failed with the failure', () async {
      stubReminderWrites(repository, const Left(DatabaseFailure('y')));
      cubit.start(sampleReminderTarget());

      await cubit.save();
      await settle();

      expect(writes(), [ReminderStatus.inProgress, ReminderStatus.failed]);
      expect(cubit.state.failure, const DatabaseFailure('y'));
      expect(cubit.state.isBusy, isFalse);
    });

    test('a second save while one runs does nothing', () async {
      cubit.start(sampleReminderTarget());

      await Future.wait([cubit.save(), cubit.save()]);

      verify(() => repository.setReminder(1078, any(), any())).called(1);
    });

    test('a repeated failure still reaches the listener', () async {
      stubReminderWrites(repository, const Left(DatabaseFailure('y')));
      cubit.start(sampleReminderTarget());

      await cubit.save();
      await cubit.save();
      await settle();

      expect(writes(), [
        ReminderStatus.inProgress,
        ReminderStatus.failed,
        ReminderStatus.inProgress,
        ReminderStatus.failed,
      ]);
    });

    test('an unchanged date goes to the data, which keeps it', () async {
      cubit.start(sampleReminderTarget(remindOn: _fourMonths));

      await cubit.save();
      await settle();

      verify(
        () => repository.setReminder(1078, OilKind.engine, _fourMonths),
      ).called(1);
      expect(writes(), [ReminderStatus.inProgress, ReminderStatus.saved]);
    });

    test('a changed date or the switch off on a stored one writes', () async {
      cubit.start(sampleReminderTarget(remindOn: _fourMonths));
      cubit.spanPicked(ReminderSpan.threeMonths);

      await cubit.save();

      verify(
        () =>
            repository.setReminder(1078, OilKind.engine, DateTime(2026, 6, 10)),
      ).called(1);

      final dropped = ReminderCubit(repository: repository)
        ..start(sampleReminderTarget(remindOn: _fourMonths))
        ..toggled(false);
      addTearDown(dropped.close);

      await dropped.save();

      verify(
        () => repository.setReminder(1078, OilKind.engine, null),
      ).called(1);
    });

    Future<(AppDatabase, SalesLocalDataSource, SaleLine)> overDatabase() async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final products = ProductsLocalDataSource(db: db);
      await products.add(sampleDraft());
      final oil = sampleLine(product: (await products.getAll()).single);
      return (db, SalesLocalDataSource(db: db), oil);
    }

    test(
      'over the database, no reminder kept off on a cleared row writes nothing',
      () async {
        final (db, source, oil) = await overDatabase();
        final first = await source.add(
          sampleSaleDraft(
            isDebt: true,
            plate: 'ق ط ر 1234',
            lines: [oil],
            remindOn: DateTime(2026, 7, 10),
          ),
        );
        await source.add(
          sampleSaleDraft(
            customerId: (await source.getInvoice(first)).customerId,
            isDebt: true,
            plate: 'ق ط ر 1234',
            lines: [oil],
          ),
        );
        final target = (await source.getInvoice(first)).reminderTargets.single;
        final saving = ReminderCubit(repository: SalesRepository(local: source))
          ..start(target)
          ..toggled(false);
        addTearDown(saving.close);

        await saving.save();

        expect(saving.state.status, ReminderStatus.saved);
        expect(
          [for (final row in await db.select(db.reminders).get()) row.saleId],
          [first],
        );
      },
    );

    test(
      'over the database, a failed reminder write keeps no typed phone',
      () async {
        final (db, source, oil) = await overDatabase();
        final saleId = await source.add(sampleSaleDraft(lines: [oil]));
        final target = (await source.getInvoice(saleId)).reminderTargets.single;
        await db.customStatement(
          'CREATE TRIGGER no_reminders BEFORE INSERT ON reminders '
          "BEGIN SELECT RAISE(ABORT, 'full'); END",
        );
        final saving = ReminderCubit(repository: SalesRepository(local: source))
          ..start(target)
          ..phoneChanged('01012345678');
        addTearDown(saving.close);

        await saving.save();

        expect(saving.state.status, ReminderStatus.failed);
        expect((await db.select(db.customers).getSingle()).phone, isNull);
      },
    );

    test('a save that ends after the cubit closed emits nothing', () async {
      final gate = Completer<Either<Failure, Unit>>();
      when(
        () => repository.setReminder(
          any(),
          any(),
          any(),
          phone: any(named: 'phone'),
        ),
      ).thenAnswer((_) => gate.future);
      cubit.start(sampleReminderTarget());

      final saving = cubit.save();
      await cubit.close();
      gate.complete(const Right(unit));
      await saving;
      await settle();

      expect(writes(), [ReminderStatus.inProgress]);
    });
  });
}
