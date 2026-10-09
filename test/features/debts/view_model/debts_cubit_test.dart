import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/debts/view_model/debts_cubit.dart';
import 'package:oil/features/debts/view_model/debts_state.dart';

import '../../../support/debts.dart';
import '../../../support/sales.dart';

final _ahmed = sampleStatement();
final _mohamed = sampleStatement(
  customer: sampleCustomer(id: 3),
  open: [
    sampleDebtInvoice(
      id: 1065,
      plate: 'ن ص ق 7310',
      total: const Money.pounds(3090),
      paid: const Money.pounds(1000),
    ),
  ],
  paidOff: [
    sampleDebtInvoice(
      id: 1001,
      plate: 'ق ط ر 1234',
      paid: const Money.pounds(500),
    ),
  ],
  payments: const [],
);

void main() {
  late MockDebtsRepository repository;
  late List<StreamController<Either<Failure, List<Statement>>>> opened;
  late DebtsCubit cubit;
  late List<DebtsState> states;

  setUp(() {
    repository = MockDebtsRepository();
    opened = [];
    when(() => repository.watchDebtors()).thenAnswer((_) {
      final controller = StreamController<Either<Failure, List<Statement>>>();
      opened.add(controller);
      return controller.stream;
    });
    cubit = DebtsCubit(repository: repository);
    states = [];
    cubit.stream.listen(states.add);
  });

  tearDown(() async {
    await cubit.close();
    for (final controller in opened) {
      await controller.close();
    }
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Future<void> deliver(Either<Failure, List<Statement>> result) async {
    opened.last.add(result);
    await settle();
  }

  DebtsLoaded loaded() => cubit.state as DebtsLoaded;

  test(
    'starts loading, then lists every debtor in the order it came',
    () async {
      expect(cubit.state, const DebtsLoading());

      cubit.watch();
      await deliver(Right([_mohamed, _ahmed]));

      expect(states, [
        DebtsLoaded(debtors: [_mohamed, _ahmed], matches: [_mohamed, _ahmed]),
      ]);
      expect(loaded().total, const Money.pounds(3390));
      expect(loaded().count, 2);
    },
  );

  test(
    'search folds the name and matches the phone and the open plates only',
    () async {
      cubit.watch();
      await deliver(Right([_mohamed, _ahmed]));

      List<Statement> matches(String query) {
        cubit.search(query);
        return loaded().matches;
      }

      expect(matches('احمد'), [_ahmed]);
      expect(matches('محمد  فتحى'), [_mohamed]);
      expect(matches('٠١٠١٢'), [_ahmed]);
      expect(matches('010'), [_ahmed]);
      expect(matches('ط م ر'), [_ahmed]);
      expect(matches('7310'), [_mohamed]);
      expect(matches('ق ط ر'), isEmpty);
      expect(matches(''), [_mohamed, _ahmed]);
    },
  );

  test(
    'the total and the count cover every debtor whatever the search',
    () async {
      cubit.watch();
      await deliver(Right([_mohamed, _ahmed]));

      cubit.search('احمد');

      expect(loaded().matches, [_ahmed]);
      expect(loaded().query, 'احمد');
      expect(loaded().total, const Money.pounds(3390));
      expect(loaded().count, 2);
    },
  );

  test('a search typed while loading applies to the first list', () async {
    cubit.watch();
    cubit.search('7310');
    expect(cubit.state, const DebtsLoading());

    await deliver(Right([_mohamed, _ahmed]));

    expect(loaded().matches, [_mohamed]);
  });

  test('a new list keeps the search, and an empty one clears it', () async {
    cubit.watch();
    await deliver(Right([_mohamed, _ahmed]));
    cubit.search('احمد');

    await deliver(Right([_ahmed]));
    expect(loaded().matches, [_ahmed]);
    expect(loaded().query, 'احمد');

    await deliver(const Right([]));
    expect(states.last, const DebtsLoaded(debtors: [], matches: []));

    await deliver(Right([_mohamed]));
    expect(loaded().matches, [_mohamed]);
  });

  test('a failing stream shows the error and clears the search', () async {
    cubit.watch();
    await deliver(Right([_mohamed, _ahmed]));
    cubit.search('احمد');

    await deliver(const Left(DatabaseFailure('x')));
    expect(cubit.state, const DebtsError(failure: DatabaseFailure('x')));

    await deliver(Right([_mohamed, _ahmed]));
    expect(loaded().matches, [_mohamed, _ahmed]);
  });

  test('retry swaps the subscription and cancels the failed one', () async {
    cubit.watch();
    await deliver(const Left(DatabaseFailure('x')));
    final failed = opened.single;

    cubit.watch();

    expect(failed.hasListener, isFalse);
    await deliver(Right([_ahmed]));
    expect(loaded().debtors, [_ahmed]);
  });

  test('close cancels the subscription', () async {
    cubit.watch();
    await cubit.close();

    expect(opened.single.hasListener, isFalse);
  });
}
