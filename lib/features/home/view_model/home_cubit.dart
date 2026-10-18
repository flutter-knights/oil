import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/money.dart';
import '../../debts/data/debts_repository.dart';
import '../../debts/model/statement.dart';
import '../../products/data/products_repository.dart';
import '../../products/model/product.dart';
import '../../sales/data/sales_repository.dart';
import '../../sales/model/costed_sale.dart';
import '../../sales/model/expense.dart';
import '../../sales/model/profit.dart';
import 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  final ProductsRepository productsRepository;
  final DebtsRepository debtsRepository;
  final SalesRepository salesRepository;
  final DateTime Function() now;
  StreamSubscription<Either<Failure, List<Product>>>? _productsSubscription;
  StreamSubscription<Either<Failure, List<Statement>>>? _debtorsSubscription;
  StreamSubscription<Either<Failure, int>>? _customersSubscription;
  StreamSubscription<Either<Failure, List<CostedSale>>>? _salesSubscription;
  StreamSubscription<Either<Failure, List<Expense>>>? _expensesSubscription;
  List<Product>? _lowStock;
  List<Statement>? _debtors;
  int? _customers;
  List<CostedSale>? _todaySales;
  List<Expense>? _todayExpenses;
  DateTime? _month;
  DateTime? _day;

  HomeCubit({
    required this.productsRepository,
    required this.debtsRepository,
    required this.salesRepository,
    this.now = DateTime.now,
  }) : super(HomeLoading(today: _dateOf(now())));

  void watch() {
    _lowStock = null;
    _debtors = null;
    _customers = null;
    final today = _today();
    final loading = HomeLoading(today: today);
    if (state != loading) emit(loading);
    final previousProducts = _productsSubscription;
    final previousDebtors = _debtorsSubscription;
    _productsSubscription = productsRepository.watchAll().listen((result) {
      if (isClosed) return;
      result.fold(_fail, (products) {
        _lowStock = runningLow(products);
        _emitLoaded();
      });
    });
    _debtorsSubscription = debtsRepository.watchDebtors().listen((result) {
      if (isClosed) return;
      result.fold(_fail, (debtors) {
        _debtors = debtors;
        _emitLoaded();
      });
    });
    previousProducts?.cancel();
    previousDebtors?.cancel();
    _watchCustomers(today);
    _watchDay(today);
  }

  void refreshDay() {
    final today = _today();
    final current = state;
    final month = _month;
    final newMonth =
        month != null &&
        (today.year != month.year || today.month != month.month);
    if (newMonth && current is! HomeError) _watchCustomers(today);
    if (_day != null && _day != today && current is! HomeError) {
      _watchDay(today);
    }
    if (today == current.today) return;
    emit(switch (current) {
      HomeLoading() => HomeLoading(today: today),
      HomeLoaded() => HomeLoaded(
        today: today,
        debt: current.debt,
        debtors: current.debtors,
        customers: current.customers,
        profit: current.profit,
        lowStock: current.lowStock,
      ),
      HomeError(:final failure) => HomeError(today: today, failure: failure),
    });
  }

  void _watchCustomers(DateTime today) {
    _month = today;
    final previous = _customersSubscription;
    _customersSubscription = salesRepository.watchMonthCustomers(today).listen((
      result,
    ) {
      if (isClosed) return;
      result.fold(_fail, (customers) {
        _customers = customers;
        _emitLoaded();
      });
    });
    previous?.cancel();
  }

  void _watchDay(DateTime today) {
    _day = today;
    _todaySales = null;
    _todayExpenses = null;
    final end = DateTime(today.year, today.month, today.day + 1);
    final previousSales = _salesSubscription;
    final previousExpenses = _expensesSubscription;
    _salesSubscription = salesRepository.watchPeriodSales(today, end).listen((
      result,
    ) {
      if (isClosed) return;
      result.fold(_fail, (sales) {
        _todaySales = sales;
        _emitLoaded();
      });
    });
    _expensesSubscription = salesRepository
        .watchPeriodExpenses(today, end)
        .listen((result) {
          if (isClosed) return;
          result.fold(_fail, (expenses) {
            _todayExpenses = expenses;
            _emitLoaded();
          });
        });
    previousSales?.cancel();
    previousExpenses?.cancel();
  }

  void _fail(Failure failure) {
    _lowStock = null;
    _debtors = null;
    _customers = null;
    _todaySales = null;
    _todayExpenses = null;
    emit(HomeError(today: state.today, failure: failure));
  }

  void _emitLoaded() {
    if (_day != state.today) return;
    final lowStock = _lowStock;
    final debtors = _debtors;
    final customers = _customers;
    final todaySales = _todaySales;
    final todayExpenses = _todayExpenses;
    if (lowStock == null ||
        debtors == null ||
        customers == null ||
        todaySales == null ||
        todayExpenses == null) {
      return;
    }
    emit(
      HomeLoaded(
        today: state.today,
        debt: debtors.fold(Money.zero, (sum, debtor) => sum + debtor.remaining),
        debtors: debtors.length,
        customers: customers,
        profit: Profit(sales: todaySales, expenses: todayExpenses).net,
        lowStock: lowStock,
      ),
    );
  }

  DateTime _today() => _dateOf(now());

  static DateTime _dateOf(DateTime clock) =>
      DateTime(clock.year, clock.month, clock.day);

  @override
  Future<void> close() async {
    await _productsSubscription?.cancel();
    await _debtorsSubscription?.cancel();
    await _customersSubscription?.cancel();
    await _salesSubscription?.cancel();
    await _expensesSubscription?.cancel();
    return super.close();
  }
}
