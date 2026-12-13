import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/sales/model/reminder.dart';
import 'package:oil/features/sales/model/reminder_draft.dart';
import 'package:oil/features/sales/view_model/new_reminder_cubit.dart';
import 'package:oil/features/sales/view_model/new_reminder_state.dart';

import '../../../support/sales.dart';

void main() {
  late MockSalesRepository repository;
  late NewReminderCubit cubit;

  setUpAll(() {
    registerFallbackValue(OilKind.engine);
    registerFallbackValue(sampleReminderDraft());
  });

  setUp(() {
    repository = MockSalesRepository();
    when(() => repository.getCustomers()).thenAnswer(
      (_) async => Right([
        sampleCustomer(
          id: 4,
          phone: '01012345678',
          plates: ['ن ص ق 7310', 'س ب ع 2190'],
        ),
      ]),
    );
    when(
      () => repository.addReminder(any()),
    ).thenAnswer((_) async => const Right(9));
    cubit = NewReminderCubit(
      repository: repository,
      now: () => DateTime(2026, 7, 10, 15, 40),
    );
  });

  tearDown(() => cubit.close());

  ReminderDraft saved() =>
      verify(() => repository.addReminder(captureAny())).captured.single
          as ReminderDraft;

  test(
    'start with a customer id preselects him, his phone and his plates',
    () async {
      await cubit.start(customerId: 4);

      expect(cubit.state.status, NewReminderStatus.editing);
      expect(cubit.state.text(NewReminderField.customerName), 'محمد فتحي');
      expect(cubit.state.text(NewReminderField.phone), '01012345678');
      expect(cubit.state.phoneFromMatch, isTrue);
      expect(cubit.state.match?.plates, ['ن ص ق 7310', 'س ب ع 2190']);
    },
  );

  test('an unknown id preselects nothing', () async {
    await cubit.start(customerId: 99);

    expect(cubit.state.status, NewReminderStatus.editing);
    expect(cubit.state.input, isEmpty);
    expect(cubit.state.match, isNull);
  });

  test('the preset customer is kept over another whose name folds alike, '
      'until the name is edited', () async {
    when(() => repository.getCustomers()).thenAnswer(
      (_) async => Right([
        sampleCustomer(id: 4, name: 'احمد سعيد', phone: '01012345678'),
        sampleCustomer(id: 7, name: 'أحمد سعيد', phone: '01198765432'),
      ]),
    );

    await cubit.start(customerId: 7);

    expect(cubit.state.match?.id, 7);
    expect(cubit.state.text(NewReminderField.phone), '01198765432');

    await cubit.submit();

    expect(saved().customerId, 7);

    cubit.fieldChanged(NewReminderField.customerName, 'احمد سعيد');

    expect(cubit.state.match?.id, 4);
  });

  test(
    'engine starts four months from the change day, gearbox a year',
    () async {
      await cubit.start();

      expect(cubit.state.changedOn, DateTime(2026, 7, 10));
      expect(cubit.state.kind, OilKind.engine);
      expect(cubit.state.activeSpan, ReminderSpan.fourMonths);
      expect(cubit.state.remindOn, DateTime(2026, 11, 10));

      cubit.kindChanged(OilKind.gearbox);
      expect(cubit.state.activeSpan, ReminderSpan.year);
      expect(cubit.state.remindOn, DateTime(2027, 7, 10));

      cubit.spanPicked(ReminderSpan.twoMonths);
      expect(cubit.state.activeSpan, ReminderSpan.twoMonths);
      expect(cubit.state.remindOn, DateTime(2026, 9, 10));
    },
  );

  test(
    'a change day a year back is kept; earlier or after today is ignored',
    () async {
      await cubit.start();

      cubit.changedOnPicked(DateTime(2025, 7, 10, 18));
      expect(cubit.state.changedOn, DateTime(2025, 7, 10));

      cubit.changedOnPicked(DateTime(2025, 7, 9));
      expect(cubit.state.changedOn, DateTime(2025, 7, 10));

      cubit.changedOnPicked(DateTime(2026, 7, 11));
      expect(cubit.state.changedOn, DateTime(2025, 7, 10));
    },
  );

  test(
    'a change day long past gives a reminder already overdue, and it still saves',
    () async {
      await cubit.start();
      cubit
        ..fieldChanged(NewReminderField.customerName, 'حسن علي')
        ..changedOnPicked(DateTime(2025, 8, 1));

      expect(cubit.state.remindOn, DateTime(2025, 12, 1));
      await cubit.submit();

      expect(cubit.state.status, NewReminderStatus.saved);
      expect(saved().remindOn, DateTime(2025, 12, 1));
    },
  );

  test('submit without a name marks it required and writes nothing', () async {
    await cubit.start();

    await cubit.submit();

    expect(cubit.state.errors, {
      NewReminderField.customerName: FieldError.required,
    });
    expect(cubit.state.status, NewReminderStatus.editing);
    verifyNever(() => repository.addReminder(any()));
  });

  test('submit sends the draft and ends saved', () async {
    await cubit.start(customerId: 4);
    cubit
      ..fieldChanged(NewReminderField.plate, ' س ب ع 2190 ')
      ..kindChanged(OilKind.gearbox)
      ..changedOnPicked(DateTime(2026, 7, 1))
      ..dayPicked(DateTime(2026, 12, 20, 9));

    await cubit.submit();

    expect(cubit.state.status, NewReminderStatus.saved);
    expect(
      saved(),
      ReminderDraft(
        customerId: 4,
        customerName: 'محمد فتحي',
        phone: '01012345678',
        plate: 'س ب ع 2190',
        kind: OilKind.gearbox,
        changedOn: DateTime(2026, 7, 1),
        remindOn: DateTime(2026, 12, 20),
      ),
    );
  });

  test('a new customer with no phone or plate sends them as null', () async {
    await cubit.start();
    cubit
      ..fieldChanged(NewReminderField.customerName, ' حسن علي ')
      ..fieldChanged(NewReminderField.phone, '  ');

    await cubit.submit();

    expect(
      saved(),
      ReminderDraft(
        customerName: 'حسن علي',
        kind: OilKind.engine,
        changedOn: DateTime(2026, 7, 10),
        remindOn: DateTime(2026, 11, 10),
      ),
    );
  });

  test('a failure ends failed with it', () async {
    when(
      () => repository.addReminder(any()),
    ).thenAnswer((_) async => const Left(DatabaseFailure('down')));
    await cubit.start();
    cubit.fieldChanged(NewReminderField.customerName, 'حسن علي');

    await cubit.submit();

    expect(cubit.state.status, NewReminderStatus.failed);
    expect(cubit.state.failure, const DatabaseFailure('down'));
  });
}
