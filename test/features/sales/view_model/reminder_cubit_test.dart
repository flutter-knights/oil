import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/sales/model/reminder.dart';
import 'package:oil/features/sales/view_model/reminder_cubit.dart';
import 'package:oil/features/sales/view_model/reminder_state.dart';

import '../../../support/sales.dart';

final _saleDay = DateTime(2026, 3, 10);
final _fourMonths = DateTime(2026, 7, 10);

ReminderTarget _target({
  String grade = '10W-40',
  DateTime? remindOn,
  bool hasPhone = true,
}) => ReminderTarget(
  saleId: 1078,
  customerId: 7,
  saleDay: _saleDay,
  oilGrade: grade,
  remindOn: remindOn,
  hasPhone: hasPhone,
);

void main() {
  late MockSalesRepository repository;
  late ReminderCubit cubit;
  late List<ReminderStatus> statuses;

  setUpAll(() {
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    repository = MockSalesRepository();
    cubit = ReminderCubit(repository: repository);
    statuses = [];
    cubit.stream.listen((state) => statuses.add(state.status));
    when(
      () => repository.setReminder(any(), any()),
    ).thenAnswer((_) async => const Right(unit));
    when(
      () => repository.setCustomerPhone(any(), any()),
    ).thenAnswer((_) async => const Right(unit));
  });

  tearDown(() => cubit.close());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  List<ReminderStatus> writes() => [
    for (final status in statuses)
      if (status != ReminderStatus.editing) status,
  ];

  group('start', () {
    test('opens on, at the grade’s months, when nothing is set', () {
      cubit.start(_target(grade: '5W-30'));

      expect(cubit.state.on, isTrue);
      expect(cubit.state.activeSpan, ReminderSpan.sixMonths);
      expect(cubit.state.day, isNull);
      expect(cubit.state.remindOn, DateTime(2026, 9, 10));
    });

    test('a grade with no rule opens on four months', () {
      cubit.start(_target(grade: ''));

      expect(cubit.state.activeSpan, ReminderSpan.fourMonths);
    });

    test('a stored date a chip makes preselects that chip, for each chip', () {
      for (final span in ReminderSpan.values) {
        cubit.start(_target(remindOn: span.dueFrom(_saleDay)));

        expect(cubit.state.on, isTrue, reason: '$span');
        expect(cubit.state.activeSpan, span, reason: '$span');
        expect(cubit.state.day, isNull, reason: '$span');
        expect(cubit.state.remindOn, span.dueFrom(_saleDay), reason: '$span');
      }
    });

    test('a stored date no chip makes becomes the picked day', () {
      final picked = DateTime(2026, 5, 1);

      cubit.start(_target(remindOn: picked));

      expect(cubit.state.on, isTrue);
      expect(cubit.state.activeSpan, isNull);
      expect(cubit.state.day, picked);
      expect(cubit.state.remindOn, picked);
    });

    test('a phone-less customer asks for a number, one with a phone not', () {
      cubit.start(_target(hasPhone: false));
      expect(cubit.state.needsPhone, isTrue);

      cubit.start(_target());
      expect(cubit.state.needsPhone, isFalse);
    });
  });

  group('choices', () {
    setUp(() => cubit.start(_target(remindOn: DateTime(2026, 5, 1))));

    test('a picked span clears the picked day', () {
      cubit.spanPicked(ReminderSpan.twoMonths);

      expect(cubit.state.activeSpan, ReminderSpan.twoMonths);
      expect(cubit.state.day, isNull);
      expect(cubit.state.remindOn, DateTime(2026, 5, 10));
    });

    test('a picked day deselects the chips and drops the clock', () {
      cubit.spanPicked(ReminderSpan.twoMonths);

      cubit.dayPicked(DateTime(2026, 8, 2, 14, 30));

      expect(cubit.state.activeSpan, isNull);
      expect(cubit.state.day, DateTime(2026, 8, 2));
      expect(cubit.state.remindOn, DateTime(2026, 8, 2));
    });

    test('the switch off has no date', () {
      cubit.toggled(false);

      expect(cubit.state.on, isFalse);
      expect(cubit.state.remindOn, isNull);

      cubit.toggled(true);

      expect(cubit.state.remindOn, DateTime(2026, 5, 1));
    });
  });

  group('save', () {
    test('writes the chosen date for the sale and saves', () async {
      cubit.start(_target(grade: '5W-30'));
      cubit.spanPicked(ReminderSpan.fourMonths);

      await cubit.save();
      await settle();

      verify(() => repository.setReminder(1078, _fourMonths)).called(1);
      verifyNever(() => repository.setCustomerPhone(any(), any()));
      expect(writes(), [ReminderStatus.inProgress, ReminderStatus.saved]);
    });

    test('a picked day is what is written', () async {
      cubit.start(_target());
      cubit.dayPicked(DateTime(2026, 8, 2));

      await cubit.save();

      verify(
        () => repository.setReminder(1078, DateTime(2026, 8, 2)),
      ).called(1);
    });

    test('the switch off saves null, which drops the reminder', () async {
      cubit.start(_target(remindOn: _fourMonths));
      cubit.toggled(false);

      await cubit.save();

      verify(() => repository.setReminder(1078, null)).called(1);
    });

    test('a typed phone is written before the reminder', () async {
      cubit.start(_target(hasPhone: false));
      cubit.phoneChanged(' 01012345678 ');

      await cubit.save();

      verifyInOrder([
        () => repository.setCustomerPhone(7, '01012345678'),
        () => repository.setReminder(1078, any()),
      ]);
    });

    test('a blank phone is not written', () async {
      cubit.start(_target(hasPhone: false));
      cubit.phoneChanged('   ');

      await cubit.save();

      verifyNever(() => repository.setCustomerPhone(any(), any()));
      verify(() => repository.setReminder(1078, any())).called(1);
    });

    test('a customer who has a phone keeps it whatever is typed', () async {
      cubit.start(_target());
      cubit.phoneChanged('01099999999');

      await cubit.save();

      verifyNever(() => repository.setCustomerPhone(any(), any()));
    });

    test(
      'a failed phone write fails the save and writes no reminder',
      () async {
        when(
          () => repository.setCustomerPhone(any(), any()),
        ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
        cubit.start(_target(hasPhone: false));
        cubit.phoneChanged('01012345678');

        await cubit.save();
        await settle();

        verifyNever(() => repository.setReminder(any(), any()));
        expect(writes(), [ReminderStatus.inProgress, ReminderStatus.failed]);
        expect(cubit.state.failure, const DatabaseFailure('x'));
      },
    );

    test('a failed reminder write emits failed with the failure', () async {
      when(
        () => repository.setReminder(any(), any()),
      ).thenAnswer((_) async => const Left(DatabaseFailure('y')));
      cubit.start(_target());

      await cubit.save();
      await settle();

      expect(writes(), [ReminderStatus.inProgress, ReminderStatus.failed]);
      expect(cubit.state.failure, const DatabaseFailure('y'));
      expect(cubit.state.isBusy, isFalse);
    });

    test('a second save while one runs does nothing', () async {
      cubit.start(_target());

      await Future.wait([cubit.save(), cubit.save()]);

      verify(() => repository.setReminder(1078, any())).called(1);
    });

    test('a repeated failure still reaches the listener', () async {
      when(
        () => repository.setReminder(any(), any()),
      ).thenAnswer((_) async => const Left(DatabaseFailure('y')));
      cubit.start(_target());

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

    test('an unchanged date writes nothing', () async {
      cubit.start(_target(remindOn: _fourMonths));

      await cubit.save();
      await settle();

      verifyNever(() => repository.setReminder(any(), any()));
      expect(writes(), [ReminderStatus.inProgress, ReminderStatus.saved]);
    });

    test('an unchanged day picked by hand writes nothing', () async {
      final picked = DateTime(2026, 5, 1);
      cubit.start(_target(remindOn: picked));
      cubit.dayPicked(DateTime(2026, 5, 1, 9));

      await cubit.save();

      verifyNever(() => repository.setReminder(any(), any()));
    });

    test('no reminder kept off writes nothing', () async {
      cubit.start(_target());
      cubit.toggled(false);

      await cubit.save();

      verifyNever(() => repository.setReminder(any(), any()));
      expect(cubit.state.status, ReminderStatus.saved);
    });

    test('an unchanged date still writes a typed phone', () async {
      cubit.start(_target(remindOn: _fourMonths, hasPhone: false));
      cubit.phoneChanged('01012345678');

      await cubit.save();

      verify(() => repository.setCustomerPhone(7, '01012345678')).called(1);
      verifyNever(() => repository.setReminder(any(), any()));
    });

    test('a changed date or the switch off on a stored one writes', () async {
      cubit.start(_target(remindOn: _fourMonths));
      cubit.spanPicked(ReminderSpan.threeMonths);

      await cubit.save();

      verify(
        () => repository.setReminder(1078, DateTime(2026, 6, 10)),
      ).called(1);

      final dropped = ReminderCubit(repository: repository)
        ..start(_target(remindOn: _fourMonths))
        ..toggled(false);
      addTearDown(dropped.close);

      await dropped.save();

      verify(() => repository.setReminder(1078, null)).called(1);
    });

    test('a save that ends after the cubit closed emits nothing', () async {
      final gate = Completer<Either<Failure, Unit>>();
      when(
        () => repository.setReminder(any(), any()),
      ).thenAnswer((_) => gate.future);
      cubit.start(_target());

      final saving = cubit.save();
      await cubit.close();
      gate.complete(const Right(unit));
      await saving;
      await settle();

      expect(writes(), [ReminderStatus.inProgress]);
    });
  });
}
