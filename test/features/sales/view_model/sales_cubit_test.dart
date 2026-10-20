import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/sale_summary.dart';
import 'package:oil/features/sales/view_model/sales_cubit.dart';
import 'package:oil/features/sales/view_model/sales_state.dart';

import '../../../support/sales.dart';

final _today = DateTime(2026, 9, 25);
final _yesterday = DateTime(2026, 9, 24);
final _tomorrow = DateTime(2026, 9, 26);

final _partial = sampleSummary(
  isDebt: true,
  plate: 'ن ص ق 7310',
  paid: const Money.pounds(1000),
);
final _cash = sampleSummary(
  id: 1064,
  customerName: 'محمود عبد الله',
  total: const Money.pounds(950),
  lineCount: 1,
);
final _nile = sampleSummary(
  id: 1062,
  customerName: 'شركة النيل للنقل',
  total: const Money.pounds(1900),
  isDebt: true,
  plate: 'ق ط ر 1234',
  lineCount: 1,
);
final _tea = sampleExpense();
final _freight = sampleExpense(
  id: 2,
  amount: const Money.pounds(100),
  title: 'مواصلات بضاعة',
);

void main() {
  late MockSalesRepository repository;
  late Map<DateTime, StreamController<Either<Failure, List<SaleSummary>>>>
  sales;
  late Map<DateTime, StreamController<Either<Failure, List<Expense>>>> expenses;
  late List<StreamController<Object>> opened;
  late DateTime clock;
  late SalesCubit cubit;
  late List<SalesState> states;

  setUp(() {
    repository = MockSalesRepository();
    sales = {};
    expenses = {};
    opened = [];
    when(() => repository.watchDay(any())).thenAnswer((invocation) {
      final controller = StreamController<Either<Failure, List<SaleSummary>>>();
      sales[invocation.positionalArguments.single as DateTime] = controller;
      opened.add(controller);
      return controller.stream;
    });
    when(() => repository.watchExpenses(any())).thenAnswer((invocation) {
      final controller = StreamController<Either<Failure, List<Expense>>>();
      expenses[invocation.positionalArguments.single as DateTime] = controller;
      opened.add(controller);
      return controller.stream;
    });
    clock = DateTime(2026, 9, 25, 15, 40);
    cubit = SalesCubit(repository: repository, now: () => clock);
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

  Future<void> deliver(
    DateTime day,
    List<SaleSummary> daySales,
    List<Expense> dayExpenses,
  ) async {
    sales[day]!.add(Right(daySales));
    expenses[day]!.add(Right(dayExpenses));
    await settle();
  }

  SalesLoaded loaded() => cubit.state as SalesLoaded;

  test(
    'starts loading today from the clock, and loads once both streams deliver',
    () async {
      expect(cubit.state, SalesLoading(day: _today, today: _today));

      cubit.watch();
      verify(() => repository.watchDay(_today)).called(1);
      verify(() => repository.watchExpenses(_today)).called(1);

      sales[_today]!.add(Right([_partial]));
      await settle();
      expect(states, isEmpty);

      expenses[_today]!.add(Right([_tea]));
      await settle();
      expect(states, [
        SalesLoaded(
          day: _today,
          today: _today,
          sales: [_partial],
          matches: [_partial],
          expenses: [_tea],
        ),
      ]);
    },
  );

  test('a new sale on the stream refreshes the day', () async {
    cubit.watch();
    await deliver(_today, [_cash], const []);

    sales[_today]!.add(Right([_partial, _cash]));
    await settle();

    expect(loaded().sales, [_partial, _cash]);
  });

  test('a failing stream shows the error until watch retries', () async {
    cubit.watch();
    expenses[_today]!.add(Right([_tea]));
    sales[_today]!.add(const Left(DatabaseFailure('x')));
    await settle();

    expect(
      cubit.state,
      isA<SalesError>()
          .having((state) => state.day, 'day', _today)
          .having((state) => state.failure, 'failure', isA<DatabaseFailure>()),
    );

    expenses[_today]!.add(Right([_tea, _freight]));
    await settle();
    expect(cubit.state, isA<SalesError>());

    final failed = sales[_today]!;
    cubit.watch();

    expect(cubit.state, SalesLoading(day: _today, today: _today));
    expect(failed.hasListener, isFalse);
    await deliver(_today, [_cash], const []);
    expect(loaded().sales, [_cash]);
  });

  test(
    'the previous day swaps both streams and cancels the old ones',
    () async {
      cubit.watch();
      await deliver(_today, [_partial], [_tea]);
      final todaySales = sales[_today]!;
      final todayExpenses = expenses[_today]!;

      cubit.previousDay();

      expect(cubit.state, SalesLoading(day: _yesterday, today: _today));
      expect(todaySales.hasListener, isFalse);
      expect(todayExpenses.hasListener, isFalse);

      await deliver(_yesterday, [_cash], const []);
      expect(
        cubit.state,
        SalesLoaded(
          day: _yesterday,
          today: _today,
          sales: [_cash],
          matches: [_cash],
          expenses: const [],
        ),
      );
    },
  );

  test(
    'the next day does nothing on today and steps forward from an earlier day',
    () async {
      cubit.watch();
      cubit.nextDay();

      expect(cubit.state.day, _today);
      verify(() => repository.watchDay(any())).called(1);

      cubit.previousDay();
      cubit.nextDay();

      expect(cubit.state, SalesLoading(day: _today, today: _today));
      verify(() => repository.watchDay(_yesterday)).called(1);
      verify(() => repository.watchDay(_today)).called(1);
    },
  );

  test('refreshing after midnight moves today to the new day', () async {
    cubit.watch();
    await deliver(_today, [_partial], [_tea]);
    final todaySales = sales[_today]!;
    final todayExpenses = expenses[_today]!;

    clock = DateTime(2026, 9, 26, 7, 30);
    cubit.refreshDay();

    expect(cubit.state, SalesLoading(day: _tomorrow, today: _tomorrow));
    verify(() => repository.watchDay(_tomorrow)).called(1);
    verify(() => repository.watchExpenses(_tomorrow)).called(1);
    expect(todaySales.hasListener, isFalse);
    expect(todayExpenses.hasListener, isFalse);
  });

  test(
    'refreshing after midnight keeps an earlier day and updates today',
    () async {
      cubit.watch();
      cubit.previousDay();
      await deliver(_yesterday, [_cash], const []);

      clock = DateTime(2026, 9, 26, 7, 30);
      cubit.refreshDay();

      expect(cubit.state, SalesLoading(day: _yesterday, today: _tomorrow));
      verify(() => repository.watchDay(_yesterday)).called(2);
      verify(() => repository.watchExpenses(_yesterday)).called(2);
    },
  );

  test('refreshing on the same day changes nothing', () async {
    cubit.watch();
    await deliver(_today, [_partial], [_tea]);
    final before = cubit.state;
    final emitted = states.length;
    verify(() => repository.watchDay(_today)).called(1);
    verify(() => repository.watchExpenses(_today)).called(1);

    clock = DateTime(2026, 9, 25, 23, 59);
    cubit.refreshDay();

    expect(cubit.state, before);
    expect(states, hasLength(emitted));
    verifyNever(() => repository.watchDay(any()));
    verifyNever(() => repository.watchExpenses(any()));
  });

  test('the next day after midnight moves to the new today', () async {
    cubit.watch();
    await deliver(_today, [_partial], [_tea]);

    clock = DateTime(2026, 9, 26, 0, 5);
    cubit.nextDay();

    expect(cubit.state, SalesLoading(day: _tomorrow, today: _tomorrow));
    verify(() => repository.watchDay(_tomorrow)).called(1);
    verify(() => repository.watchExpenses(_tomorrow)).called(1);
  });

  test(
    'search folds the name and matches the invoice number and the plate',
    () async {
      cubit.watch();
      await deliver(_today, [_partial, _cash, _nile], [_tea, _freight]);

      List<SaleSummary> matches(String query) {
        cubit.search(query);
        return loaded().matches;
      }

      expect(matches('شركه  النيل'), [_nile]);
      expect(matches('محمد'), [_partial]);
      expect(matches('1064'), [_cash]);
      expect(matches('7310'), [_partial]);
      expect(matches('ق ط ر'), [_nile]);
      expect(matches(''), [_partial, _cash, _nile]);
    },
  );

  test('the metrics cover the whole day whatever the search', () async {
    cubit.watch();
    await deliver(_today, [_partial, _cash, _nile], [_tea, _freight]);

    cubit.search('1064');

    final state = loaded();
    expect(state.matches, [_cash]);
    expect(state.query, '1064');
    expect(state.total, const Money.pounds(5940));
    expect(state.debtCount, 2);
    expect(state.expensesTotal, const Money.pounds(150));
  });

  test('a voided sale stays in the list but out of the metrics', () async {
    final voided = sampleSummary(
      id: 1066,
      isDebt: true,
      plate: 'ر ط س 9001',
      total: const Money.pounds(777),
      isVoided: true,
    );
    cubit.watch();
    await deliver(_today, [_partial, _cash, _nile, voided], [_tea, _freight]);

    final state = loaded();
    expect(state.sales, contains(voided));
    expect(state.total, const Money.pounds(5940));
    expect(state.debtCount, 2);
  });

  test('a search typed while loading holds across a day change', () async {
    cubit.watch();
    cubit.search('النيل');
    expect(cubit.state, isA<SalesLoading>());

    cubit.previousDay();
    await deliver(_yesterday, [_partial, _nile], const []);

    expect(loaded().matches, [_nile]);
    expect(loaded().query, 'النيل');
  });

  test('close cancels both subscriptions', () async {
    cubit.watch();
    await cubit.close();

    expect(sales[_today]!.hasListener, isFalse);
    expect(expenses[_today]!.hasListener, isFalse);
  });
}
