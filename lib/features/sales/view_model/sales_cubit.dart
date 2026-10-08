import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/search_text.dart';
import '../data/sales_repository.dart';
import '../model/expense.dart';
import '../model/sale_summary.dart';
import 'sales_state.dart';

class SalesCubit extends Cubit<SalesState> {
  final SalesRepository repository;
  final DateTime Function() now;
  StreamSubscription<Either<Failure, List<SaleSummary>>>? _salesSubscription;
  StreamSubscription<Either<Failure, List<Expense>>>? _expensesSubscription;
  List<SaleSummary>? _sales;
  List<Expense>? _expenses;
  String _query = '';

  SalesCubit({required this.repository, this.now = DateTime.now})
    : super(_firstState(now()));

  static SalesLoading _firstState(DateTime clock) {
    final today = DateTime(clock.year, clock.month, clock.day);
    return SalesLoading(day: today, today: today);
  }

  void watch() => _show(state.day);

  void previousDay() => _show(_shift(state.day, -1));

  void nextDay() {
    if (!state.day.isBefore(_today())) return;
    _show(_shift(state.day, 1));
  }

  void refreshDay() {
    final today = _today();
    if (today == state.today) return;
    _show(state.day == state.today ? today : state.day);
  }

  void search(String query) {
    _query = query;
    if (state is SalesLoaded) _emitLoaded();
  }

  void _show(DateTime day) {
    _sales = null;
    _expenses = null;
    final loading = SalesLoading(day: day, today: _today());
    if (state != loading) emit(loading);
    final previousSales = _salesSubscription;
    final previousExpenses = _expensesSubscription;
    _salesSubscription = repository.watchDay(day).listen((result) {
      if (isClosed) return;
      result.fold(_fail, (sales) {
        _sales = sales;
        _emitLoaded();
      });
    });
    _expensesSubscription = repository.watchExpenses(day).listen((result) {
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
    emit(SalesError(day: state.day, today: state.today, failure: failure));
  }

  void _emitLoaded() {
    final sales = _sales;
    final expenses = _expenses;
    if (sales == null || expenses == null) return;
    final query = SearchText.fold(_query);
    emit(
      SalesLoaded(
        day: state.day,
        today: state.today,
        sales: sales,
        matches: query.isEmpty
            ? sales
            : [
                for (final sale in sales)
                  if (_matches(sale, query)) sale,
              ],
        expenses: expenses,
        query: _query,
      ),
    );
  }

  bool _matches(SaleSummary sale, String query) => [
    sale.customerName,
    '${sale.id}',
    ?sale.plate,
  ].any((field) => SearchText.fold(field).contains(query));

  DateTime _today() {
    final clock = now();
    return DateTime(clock.year, clock.month, clock.day);
  }

  DateTime _shift(DateTime day, int days) =>
      DateTime(day.year, day.month, day.day + days);

  @override
  Future<void> close() async {
    await _salesSubscription?.cancel();
    await _expensesSubscription?.cancel();
    return super.close();
  }
}
