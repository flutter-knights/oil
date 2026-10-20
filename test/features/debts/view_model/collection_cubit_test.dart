import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/allocation.dart';
import 'package:oil/features/debts/view_model/collection_cubit.dart';
import 'package:oil/features/debts/view_model/collection_state.dart';

import '../../../support/debts.dart';

void main() {
  late MockDebtsRepository repository;
  late CollectionCubit cubit;
  late List<CollectionState> states;

  setUpAll(() => registerFallbackValue(Money.zero));

  setUp(() {
    repository = MockDebtsRepository();
    cubit = CollectionCubit(repository: repository)..start(sampleStatement());
    states = [];
    cubit.stream.listen(states.add);
  });

  tearDown(() => cubit.close());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  void answer(Money amount, Either<Failure, List<int>> result) => when(
    () => repository.addCollection(12, amount),
  ).thenAnswer((_) async => result);

  Iterable<CollectionStatus> statuses() => states.map((state) => state.status);

  test('starts on the statement with no amount and no preview', () {
    expect(cubit.state, CollectionState(statement: sampleStatement()));
    expect(cubit.state.value, isNull);
    expect(cubit.state.allocations, isEmpty);
  });

  test('no preview until the amount is valid, and none above it', () {
    for (final text in ['', '0', '12a', '1.5', '1,301']) {
      cubit.amountChanged(text);

      expect(cubit.state.value, isNull, reason: text);
      expect(cubit.state.allocations, isEmpty, reason: text);
    }
  });

  test('1,000 goes 300 to 1042 and 700 to 1057, leaving 300', () {
    cubit.amountChanged('1,000');

    expect(cubit.state.typed, const Money.pounds(1000));
    expect(cubit.state.value, const Money.pounds(1000));
    expect(cubit.state.allocations, const [
      Allocation(saleId: 1042, amount: Money.pounds(300)),
      Allocation(saleId: 1057, amount: Money.pounds(700)),
    ]);
    expect(cubit.state.after, const Money.pounds(300));
  });

  test('the whole remaining is valid and closes every open invoice', () {
    cubit.amountChanged('1,300');

    expect(cubit.state.value, const Money.pounds(1300));
    expect(cubit.state.allocations, const [
      Allocation(saleId: 1042, amount: Money.pounds(300)),
      Allocation(saleId: 1057, amount: Money.pounds(1000)),
    ]);
    expect(cubit.state.after, Money.zero);
  });

  test('«١٬٣٠٠» in Arabic-Indic digits is the whole remaining', () async {
    answer(const Money.pounds(1300), const Right([1042, 1057]));
    cubit.amountChanged('١٬٣٠٠');

    expect(cubit.state.value, const Money.pounds(1300));
    expect(cubit.state.allocations, const [
      Allocation(saleId: 1042, amount: Money.pounds(300)),
      Allocation(saleId: 1057, amount: Money.pounds(1000)),
    ]);

    await cubit.submit();

    expect(cubit.state.error, isNull);
    expect(cubit.state.status, CollectionStatus.saved);
    verify(
      () => repository.addCollection(12, const Money.pounds(1300)),
    ).called(1);
  });

  test(
    'submit asks for an amount, a whole number above 0, within the remaining',
    () async {
      await cubit.submit();
      expect(cubit.state.error, FieldError.required);

      for (final text in ['0', '12a', '1.5']) {
        cubit.amountChanged(text);
        await cubit.submit();
        expect(cubit.state.error, FieldError.invalidNumber, reason: text);
      }

      cubit.amountChanged('1,301');
      await cubit.submit();
      expect(cubit.state.error, FieldError.aboveRemaining);

      verifyNever(() => repository.addCollection(any(), any()));
    },
  );

  test('typing clears the error, and the same text emits nothing', () async {
    await cubit.submit();

    cubit.amountChanged('500');
    cubit.amountChanged('500');
    await settle();

    expect(cubit.state.error, isNull);
    expect(states.where((state) => state.amount == '500'), hasLength(1));
  });

  test('a valid amount saves through inProgress to saved', () async {
    answer(const Money.pounds(1000), const Right([1042]));
    cubit.amountChanged('1,000');

    await cubit.submit();
    await settle();

    verify(
      () => repository.addCollection(12, const Money.pounds(1000)),
    ).called(1);
    expect(
      statuses(),
      containsAllInOrder([CollectionStatus.inProgress, CollectionStatus.saved]),
    );
    expect(cubit.state.closed, [1042]);
    expect(cubit.state.isBusy, isTrue);
  });

  test('the whole remaining saves and reports both invoices closed', () async {
    answer(const Money.pounds(1300), const Right([1042, 1057]));
    cubit.amountChanged('1,300');

    await cubit.submit();

    expect(cubit.state.status, CollectionStatus.saved);
    expect(cubit.state.value, const Money.pounds(1300));
    expect(cubit.state.closed, [1042, 1057]);
  });

  test('a second tap while saving, or after, saves once', () async {
    final saving = Completer<Either<Failure, List<int>>>();
    when(
      () => repository.addCollection(any(), any()),
    ).thenAnswer((_) => saving.future);
    cubit.amountChanged('500');

    final first = cubit.submit();
    await cubit.submit();
    saving.complete(const Right([]));
    await first;
    await cubit.submit();

    verify(() => repository.addCollection(any(), any())).called(1);
  });

  test('editing the amount while saving changes nothing', () async {
    final saving = Completer<Either<Failure, List<int>>>();
    when(
      () => repository.addCollection(any(), any()),
    ).thenAnswer((_) => saving.future);
    cubit.amountChanged('1,000');

    final submitted = cubit.submit();
    cubit.amountChanged('');
    cubit.amountChanged('100');
    expect(cubit.state.amount, '1,000');
    saving.complete(const Right([1042]));
    await submitted;

    expect(cubit.state.status, CollectionStatus.saved);
    expect(cubit.state.amount, '1,000');
    expect(cubit.state.value, const Money.pounds(1000));
  });

  test(
    'a failed save keeps the amount, and a second failure fires again',
    () async {
      answer(const Money.pounds(500), const Left(DatabaseFailure('x')));
      cubit.amountChanged('500');

      await cubit.submit();
      await cubit.submit();
      await settle();

      expect(
        statuses().where((status) => status == CollectionStatus.failed),
        hasLength(2),
      );
      expect(cubit.state.amount, '500');
      expect(cubit.state.failure, isA<DatabaseFailure>());
      expect(cubit.state.isBusy, isFalse);
    },
  );

  test('a save that lands after close emits nothing', () async {
    final saving = Completer<Either<Failure, List<int>>>();
    when(
      () => repository.addCollection(any(), any()),
    ).thenAnswer((_) => saving.future);
    cubit.amountChanged('500');

    final submitting = cubit.submit();
    await cubit.close();
    saving.complete(const Right([]));
    await submitting;

    expect(cubit.state.status, CollectionStatus.inProgress);
  });

  group('choosing an invoice', () {
    test('the whole amount goes to the chosen invoice', () {
      cubit.chooseInvoice(1057);
      cubit.amountChanged('500');

      expect(cubit.state.ceiling, const Money.pounds(1000));
      expect(cubit.state.allocations, const [
        Allocation(saleId: 1057, amount: Money.pounds(500)),
      ]);
      expect(cubit.state.after, const Money.pounds(800));
    });

    test('above the chosen invoice is refused with its own message', () async {
      cubit.chooseInvoice(1042);
      cubit.amountChanged('500');

      expect(cubit.state.value, isNull);
      await cubit.submit();

      expect(cubit.state.error, FieldError.aboveInvoiceRemaining);
      verifyNever(
        () => repository.addCollection(
          any(),
          any(),
          saleId: any(named: 'saleId'),
        ),
      );
    });

    test('submit sends the chosen invoice', () async {
      when(
        () =>
            repository.addCollection(12, const Money.pounds(500), saleId: 1057),
      ).thenAnswer((_) async => const Right([]));
      cubit.chooseInvoice(1057);
      cubit.amountChanged('500');

      await cubit.submit();

      expect(cubit.state.status, CollectionStatus.saved);
      verify(
        () =>
            repository.addCollection(12, const Money.pounds(500), saleId: 1057),
      ).called(1);
    });

    test('choose mode with no invoice picked refuses to submit', () async {
      cubit.amountChanged('500');
      cubit.choose(true);

      expect(cubit.state.needsPick, isTrue);
      await cubit.submit();

      expect(cubit.state.status, CollectionStatus.editing);
      verifyNever(
        () => repository.addCollection(
          any(),
          any(),
          saleId: any(named: 'saleId'),
        ),
      );
    });

    test('choosing none goes back to oldest first', () {
      cubit.choose(true);
      cubit.chooseInvoice(1057);
      cubit.choose(false);
      cubit.amountChanged('1,000');

      expect(cubit.state.saleId, isNull);
      expect(cubit.state.allocations, const [
        Allocation(saleId: 1042, amount: Money.pounds(300)),
        Allocation(saleId: 1057, amount: Money.pounds(700)),
      ]);
    });
  });
}
