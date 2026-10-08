import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/expense_draft.dart';
import 'package:oil/features/sales/view_model/expense_cubit.dart';
import 'package:oil/features/sales/view_model/expense_state.dart';

import '../../../support/sales.dart';

final _day = DateTime(2026, 9, 25);

void main() {
  late MockSalesRepository repository;
  late ExpenseCubit cubit;
  late List<ExpenseStatus> statuses;

  setUpAll(
    () =>
        registerFallbackValue(ExpenseDraft(spentAt: _day, amount: Money.zero)),
  );

  setUp(() {
    repository = MockSalesRepository();
    when(
      () => repository.recentExpenseTitles(),
    ).thenAnswer((_) async => const Right(['شاي وقهوة', 'مواصلات بضاعة']));
    cubit = ExpenseCubit(
      repository: repository,
      now: () => DateTime(2026, 10, 8, 15, 40, 12),
    );
    statuses = [];
    cubit.stream.listen((state) => statuses.add(state.status));
  });

  tearDown(() => cubit.close());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('a new expense starts empty and loads the recent titles', () async {
    await cubit.start(_day);

    expect(
      cubit.state,
      ExpenseState(day: _day, titles: const ['شاي وقهوة', 'مواصلات بضاعة']),
    );
    expect(cubit.state.isEditing, isFalse);
  });

  test(
    'a failed title read leaves the chips out and the form usable',
    () async {
      when(
        () => repository.recentExpenseTitles(),
      ).thenAnswer((_) async => const Left(DatabaseFailure('x')));

      await cubit.start(_day);

      expect(cubit.state, ExpenseState(day: _day));
    },
  );

  test('editing seeds the amount in whole pounds and the title', () async {
    await cubit.start(_day, sampleExpense());

    expect(cubit.state.isEditing, isTrue);
    expect((cubit.state.amount, cubit.state.title), ('50', 'شاي وقهوة'));
  });

  test('the amount is required, a whole number and above zero', () async {
    await cubit.start(_day);

    await cubit.submit();
    expect(cubit.state.errors, {ExpenseField.amount: FieldError.required});

    for (final text in ['0', '12a', '1.5']) {
      cubit.amountChanged(text);
      await cubit.submit();
      expect(cubit.state.errors, {
        ExpenseField.amount: FieldError.invalidNumber,
      }, reason: text);
    }
    verifyNever(() => repository.addExpense(any()));
  });

  test('typing clears the amount error', () async {
    await cubit.start(_day);
    await cubit.submit();

    cubit.amountChanged('5');

    expect(cubit.state.errors, isEmpty);
  });

  test(
    'a new expense saves on the shown day at the current time, trimmed',
    () async {
      when(
        () => repository.addExpense(any()),
      ).thenAnswer((_) async => const Right(3));
      await cubit.start(_day);
      cubit.amountChanged('1,500');
      cubit.titleChanged('  كهربا ');

      await cubit.submit();
      await settle();

      verify(
        () => repository.addExpense(
          ExpenseDraft(
            spentAt: DateTime(2026, 9, 25, 15, 40, 12),
            amount: const Money.pounds(1500),
            title: 'كهربا',
          ),
        ),
      ).called(1);
      expect(
        statuses,
        containsAllInOrder([ExpenseStatus.inProgress, ExpenseStatus.saved]),
      );
    },
  );

  test('a blank description is saved as none', () async {
    when(
      () => repository.addExpense(any()),
    ).thenAnswer((_) async => const Right(3));
    await cubit.start(_day);
    cubit.amountChanged('50');
    cubit.titleChanged('   ');

    await cubit.submit();

    verify(
      () => repository.addExpense(
        ExpenseDraft(
          spentAt: DateTime(2026, 9, 25, 15, 40, 12),
          amount: const Money.pounds(50),
        ),
      ),
    ).called(1);
  });

  test('an edit keeps the expense time', () async {
    when(
      () => repository.updateExpense(any(), any()),
    ).thenAnswer((_) async => const Right(unit));
    await cubit.start(_day, sampleExpense());
    cubit.amountChanged('75');

    await cubit.submit();

    verify(
      () => repository.updateExpense(
        1,
        ExpenseDraft(
          spentAt: DateTime(2026, 9, 25, 11, 20),
          amount: const Money.pounds(75),
          title: 'شاي وقهوة',
        ),
      ),
    ).called(1);
    verifyNever(() => repository.addExpense(any()));
    expect(cubit.state.status, ExpenseStatus.saved);
  });

  test('delete removes the expense being edited', () async {
    when(
      () => repository.deleteExpense(1),
    ).thenAnswer((_) async => const Right(unit));
    await cubit.start(_day, sampleExpense());

    await cubit.delete();
    await settle();

    verify(() => repository.deleteExpense(1)).called(1);
    expect(
      statuses,
      containsAllInOrder([ExpenseStatus.inProgress, ExpenseStatus.deleted]),
    );
  });

  test('delete does nothing for a new expense', () async {
    await cubit.start(_day);

    await cubit.delete();

    verifyNever(() => repository.deleteExpense(any()));
  });

  test('a second tap while saving, or after, saves once', () async {
    final saving = Completer<Either<Failure, int>>();
    when(() => repository.addExpense(any())).thenAnswer((_) => saving.future);
    await cubit.start(_day);
    cubit.amountChanged('50');

    final first = cubit.submit();
    await cubit.submit();
    saving.complete(const Right(3));
    await first;
    await cubit.submit();

    verify(() => repository.addExpense(any())).called(1);
  });

  test(
    'a failed save keeps the input, and a second failure fires again',
    () async {
      when(
        () => repository.addExpense(any()),
      ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
      await cubit.start(_day);
      cubit.amountChanged('50');

      await cubit.submit();
      await cubit.submit();
      await settle();

      expect(
        statuses.where((status) => status == ExpenseStatus.failed),
        hasLength(2),
      );
      expect(cubit.state.amount, '50');
      expect(cubit.state.failure, isA<DatabaseFailure>());
    },
  );
}
