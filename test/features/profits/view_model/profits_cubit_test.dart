import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/profits/model/profit_period.dart';
import 'package:oil/features/profits/view_model/profits_cubit.dart';
import 'package:oil/features/profits/view_model/profits_state.dart';
import 'package:oil/features/sales/model/costed_sale.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/profit.dart';

import '../../../support/sales.dart';

const _failure = DatabaseFailure('x');
final _sale = sampleCostedSale();
final _tea = sampleExpense();
final _sep24 = DateTime(2026, 9, 24);
final _sep25 = DateTime(2026, 9, 25);
final _sep26 = DateTime(2026, 9, 26);
final _sep27 = DateTime(2026, 9, 27);
final _sep19 = DateTime(2026, 9, 19);
final _aug = DateTime(2026, 8);
final _sep = DateTime(2026, 9);
final _oct = DateTime(2026, 10);
final _nov = DateTime(2026, 11);

void main() {
  late MockSalesRepository repository;
  late Map<DateTime, StreamController<Either<Failure, List<CostedSale>>>> sales;
  late Map<DateTime, StreamController<Either<Failure, List<Expense>>>> expenses;
  late List<StreamController<Object>> opened;
  late DateTime clock;
  late ProfitsCubit cubit;
  late List<ProfitsState> states;

  setUp(() {
    repository = MockSalesRepository();
    sales = {};
    expenses = {};
    opened = [];
    when(() => repository.watchPeriodSales(any(), any())).thenAnswer((
      invocation,
    ) {
      final controller = StreamController<Either<Failure, List<CostedSale>>>();
      sales[invocation.positionalArguments.first as DateTime] = controller;
      opened.add(controller);
      return controller.stream;
    });
    when(() => repository.watchPeriodExpenses(any(), any())).thenAnswer((
      invocation,
    ) {
      final controller = StreamController<Either<Failure, List<Expense>>>();
      expenses[invocation.positionalArguments.first as DateTime] = controller;
      opened.add(controller);
      return controller.stream;
    });
    clock = DateTime(2026, 9, 25, 15, 40);
    cubit = ProfitsCubit(repository: repository, now: () => clock);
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
    DateTime start,
    List<CostedSale> periodSales,
    List<Expense> periodExpenses,
  ) async {
    sales[start]!.add(Right(periodSales));
    expenses[start]!.add(Right(periodExpenses));
    await settle();
  }

  ProfitsLoaded loaded() => cubit.state as ProfitsLoaded;

  ProfitsCubit another() {
    final other = ProfitsCubit(repository: repository, now: () => clock);
    addTearDown(other.close);
    return other;
  }

  test('starts on today\'s day, and loads once both streams deliver', () async {
    expect(
      cubit.state,
      ProfitsLoading(period: ProfitPeriod.day, start: _sep25, today: _sep25),
    );

    cubit.watch();
    verify(() => repository.watchPeriodSales(_sep25, _sep26)).called(1);
    verify(() => repository.watchPeriodExpenses(_sep25, _sep26)).called(1);

    sales[_sep25]!.add(Right([_sale]));
    await settle();
    expect(states, isEmpty);

    expenses[_sep25]!.add(Right([_tea]));
    await settle();
    expect(states, [
      ProfitsLoaded(
        period: ProfitPeriod.day,
        start: _sep25,
        today: _sep25,
        profit: Profit(sales: [_sale], expenses: [_tea]),
      ),
    ]);
  });

  test('a later emission updates the profit', () async {
    cubit.watch();
    await deliver(_sep25, [_sale], [_tea]);

    sales[_sep25]!.add(Right([_sale, sampleCostedSale(id: 2)]));
    await settle();

    expect(loaded().profit.salesProfit, const Money.pounds(200));
  });

  test(
    'select lands on the current week and month; the same kind calls nothing',
    () async {
      cubit.watch();

      cubit.select(ProfitPeriod.week);
      expect(
        cubit.state,
        ProfitsLoading(period: ProfitPeriod.week, start: _sep19, today: _sep25),
      );

      cubit.select(ProfitPeriod.month);
      expect(
        cubit.state,
        ProfitsLoading(period: ProfitPeriod.month, start: _sep, today: _sep25),
      );

      final emitted = states.length;
      cubit.select(ProfitPeriod.month);

      expect(states, hasLength(emitted));
      verify(() => repository.watchPeriodSales(_sep25, _sep26)).called(1);
      verify(() => repository.watchPeriodExpenses(_sep25, _sep26)).called(1);
      verify(() => repository.watchPeriodSales(_sep19, _sep26)).called(1);
      verify(() => repository.watchPeriodExpenses(_sep19, _sep26)).called(1);
      verify(() => repository.watchPeriodSales(_sep, _oct)).called(1);
      verify(() => repository.watchPeriodExpenses(_sep, _oct)).called(1);
      verifyNoMoreInteractions(repository);
    },
  );

  test('select from a past period lands on the current one', () {
    cubit.select(ProfitPeriod.month);
    cubit.previous();

    cubit.select(ProfitPeriod.week);

    expect(
      cubit.state,
      ProfitsLoading(period: ProfitPeriod.week, start: _sep19, today: _sep25),
    );
  });

  test(
    'previous and next step one period, and next stops at the current one',
    () async {
      cubit.select(ProfitPeriod.month);

      cubit.previous();
      expect(
        cubit.state,
        ProfitsLoading(period: ProfitPeriod.month, start: _aug, today: _sep25),
      );
      verify(() => repository.watchPeriodSales(_aug, _sep)).called(1);
      verify(() => repository.watchPeriodExpenses(_aug, _sep)).called(1);

      cubit.next();
      expect(
        cubit.state,
        ProfitsLoading(period: ProfitPeriod.month, start: _sep, today: _sep25),
      );
      verify(() => repository.watchPeriodSales(_sep, _oct)).called(2);
      verify(() => repository.watchPeriodExpenses(_sep, _oct)).called(2);

      final emitted = states.length;
      cubit.next();

      expect(states, hasLength(emitted));
      verifyNoMoreInteractions(repository);
    },
  );

  test(
    'on the 1st one step back on the month reaches the month that just closed',
    () {
      clock = DateTime(2026, 10, 1, 9);
      final first = another();

      first.select(ProfitPeriod.month);
      verify(() => repository.watchPeriodSales(_oct, _nov)).called(1);

      first.previous();

      expect(
        first.state,
        ProfitsLoading(period: ProfitPeriod.month, start: _sep, today: _oct),
      );
      verify(() => repository.watchPeriodSales(_sep, _oct)).called(1);
      verify(() => repository.watchPeriodExpenses(_sep, _oct)).called(1);
    },
  );

  test('the next day after midnight moves to the new today', () async {
    cubit.watch();
    await deliver(_sep25, [_sale], [_tea]);

    clock = DateTime(2026, 9, 26, 0, 5);
    cubit.next();

    expect(
      cubit.state,
      ProfitsLoading(period: ProfitPeriod.day, start: _sep26, today: _sep26),
    );
    verify(() => repository.watchPeriodSales(_sep26, _sep27)).called(1);
    verify(() => repository.watchPeriodExpenses(_sep26, _sep27)).called(1);

    final emitted = states.length;
    cubit.next();

    expect(states, hasLength(emitted));
    verifyNever(() => repository.watchPeriodSales(_sep27, any()));
  });

  test('refreshing on the same day changes nothing', () async {
    cubit.watch();
    await deliver(_sep25, [_sale], [_tea]);
    final emitted = states.length;
    verify(() => repository.watchPeriodSales(_sep25, _sep26)).called(1);
    verify(() => repository.watchPeriodExpenses(_sep25, _sep26)).called(1);

    clock = DateTime(2026, 9, 25, 23, 59);
    cubit.refreshDay();

    expect(states, hasLength(emitted));
    verifyNoMoreInteractions(repository);
  });

  test('refreshing after midnight on today moves to the new day', () async {
    cubit.watch();
    await deliver(_sep25, [_sale], [_tea]);

    clock = DateTime(2026, 9, 26, 7, 30);
    cubit.refreshDay();

    expect(
      cubit.state,
      ProfitsLoading(period: ProfitPeriod.day, start: _sep26, today: _sep26),
    );
    verify(() => repository.watchPeriodSales(_sep26, _sep27)).called(1);
    verify(() => repository.watchPeriodExpenses(_sep26, _sep27)).called(1);
  });

  test('refreshing on a past period keeps it and moves today', () async {
    cubit.watch();
    cubit.previous();
    await deliver(_sep24, [_sale], [_tea]);

    clock = DateTime(2026, 9, 26, 7, 30);
    cubit.refreshDay();

    expect(
      cubit.state,
      ProfitsLoading(period: ProfitPeriod.day, start: _sep24, today: _sep26),
    );
    verify(() => repository.watchPeriodSales(_sep24, _sep25)).called(2);
  });

  test(
    'refreshing on the current month keeps its start; on the current week a Saturday opens the next',
    () {
      final week = another();
      cubit.select(ProfitPeriod.month);
      week.select(ProfitPeriod.week);

      clock = DateTime(2026, 9, 26, 8);
      cubit.refreshDay();
      week.refreshDay();

      expect(
        cubit.state,
        ProfitsLoading(period: ProfitPeriod.month, start: _sep, today: _sep26),
      );
      expect(
        week.state,
        ProfitsLoading(period: ProfitPeriod.week, start: _sep26, today: _sep26),
      );
      verify(
        () => repository.watchPeriodSales(_sep26, DateTime(2026, 10, 3)),
      ).called(1);
    },
  );

  test('a failing stream shows the error until watch retries', () async {
    cubit.watch();
    sales[_sep25]!.add(Right([_sale]));
    expenses[_sep25]!.add(const Left(_failure));
    await settle();

    expect(
      cubit.state,
      ProfitsError(
        period: ProfitPeriod.day,
        start: _sep25,
        today: _sep25,
        failure: _failure,
      ),
    );

    cubit.watch();

    expect(
      cubit.state,
      ProfitsLoading(period: ProfitPeriod.day, start: _sep25, today: _sep25),
    );
    verify(() => repository.watchPeriodSales(_sep25, _sep26)).called(2);
    verify(() => repository.watchPeriodExpenses(_sep25, _sep26)).called(2);
    await deliver(_sep25, [_sale], [_tea]);
    expect(loaded().profit, Profit(sales: [_sale], expenses: [_tea]));

    sales[_sep25]!.add(const Left(_failure));
    await settle();

    expect(
      cubit.state,
      ProfitsError(
        period: ProfitPeriod.day,
        start: _sep25,
        today: _sep25,
        failure: _failure,
      ),
    );
  });

  test(
    'a period change waits for both new streams, so two periods never mix',
    () async {
      cubit.watch();
      await deliver(_sep25, [_sale], [_tea]);
      final earlier = sampleCostedSale(total: const Money.pounds(500));

      cubit.previous();
      sales[_sep24]!.add(Right([earlier]));
      await settle();

      expect(
        cubit.state,
        ProfitsLoading(period: ProfitPeriod.day, start: _sep24, today: _sep25),
      );

      expenses[_sep24]!.add(const Right([]));
      await settle();

      expect(loaded().profit, Profit(sales: [earlier], expenses: const []));
    },
  );

  test(
    'a period change cancels the old subscriptions, and close cancels both',
    () async {
      cubit.watch();
      final todaySales = sales[_sep25]!;
      final todayExpenses = expenses[_sep25]!;

      cubit.previous();

      expect(todaySales.hasListener, isFalse);
      expect(todayExpenses.hasListener, isFalse);
      expect(sales[_sep24]!.hasListener, isTrue);

      await cubit.close();

      expect(sales[_sep24]!.hasListener, isFalse);
      expect(expenses[_sep24]!.hasListener, isFalse);
    },
  );

  test('a stream that delivers after close emits nothing', () async {
    cubit.watch();
    sales[_sep25]!.add(Right([_sale]));
    expenses[_sep25]!.add(Right([_tea]));

    await cubit.close();
    await settle();

    expect(states, isEmpty);
  });
}
