import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../sales/data/sales_repository.dart';
import '../../sales/model/costed_sale.dart';
import '../../sales/model/expense.dart';
import '../../sales/model/profit.dart';
import '../model/profit_period.dart';
import 'profits_state.dart';

class ProfitsCubit extends Cubit<ProfitsState> {
  final SalesRepository repository;
  final DateTime Function() now;
  StreamSubscription<Either<Failure, List<CostedSale>>>? _salesSubscription;
  StreamSubscription<Either<Failure, List<Expense>>>? _expensesSubscription;
  List<CostedSale>? _sales;
  List<Expense>? _expenses;

  ProfitsCubit({required this.repository, this.now = DateTime.now})
    : super(_firstState(now()));

  static ProfitsLoading _firstState(DateTime clock) {
    final today = DateTime(clock.year, clock.month, clock.day);
    return ProfitsLoading(period: ProfitPeriod.day, start: today, today: today);
  }

  void watch() => _show(state.period, state.start);

  void select(ProfitPeriod period) {
    if (period == state.period) return;
    _show(period, period.startOf(_today()));
  }

  void previous() => _show(state.period, state.period.shift(state.start, -1));

  void next() {
    final period = state.period;
    if (!state.start.isBefore(period.startOf(_today()))) return;
    _show(period, period.shift(state.start, 1));
  }

  void refreshDay() {
    final today = _today();
    if (today == state.today) return;
    _show(
      state.period,
      state.isCurrent ? state.period.startOf(today) : state.start,
    );
  }

  void _show(ProfitPeriod period, DateTime start) {
    _sales = null;
    _expenses = null;
    final loading = ProfitsLoading(
      period: period,
      start: start,
      today: _today(),
    );
    if (state != loading) emit(loading);
    final end = period.shift(start, 1);
    final previousSales = _salesSubscription;
    final previousExpenses = _expensesSubscription;
    _salesSubscription = repository.watchPeriodSales(start, end).listen((
      result,
    ) {
      if (isClosed) return;
      result.fold(_fail, (sales) {
        _sales = sales;
        _emitLoaded();
      });
    });
    _expensesSubscription = repository.watchPeriodExpenses(start, end).listen((
      result,
    ) {
      if (isClosed) return;
      result.fold(_fail, (expenses) {
        _expenses = expenses;
        _emitLoaded();
      });
    });
    previousSales?.cancel();
    previousExpenses?.cancel();
  }

  void _fail(Failure failure) {
    _sales = null;
    _expenses = null;
    emit(
      ProfitsError(
        period: state.period,
        start: state.start,
        today: state.today,
        failure: failure,
      ),
    );
  }

  void _emitLoaded() {
    final sales = _sales;
    final expenses = _expenses;
    if (sales == null || expenses == null) return;
    emit(
      ProfitsLoaded(
        period: state.period,
        start: state.start,
        today: state.today,
        profit: Profit(sales: sales, expenses: expenses),
      ),
    );
  }

  DateTime _today() {
    final clock = now();
    return DateTime(clock.year, clock.month, clock.day);
  }

  @override
  Future<void> close() async {
    await _salesSubscription?.cancel();
    await _expensesSubscription?.cancel();
    return super.close();
  }
}
