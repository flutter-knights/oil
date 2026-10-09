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
import 'home_state.dart';

class HomeCubit extends Cubit<HomeState> {
  final ProductsRepository productsRepository;
  final DebtsRepository debtsRepository;
  final SalesRepository salesRepository;
  final DateTime Function() now;
  StreamSubscription<Either<Failure, List<Product>>>? _productsSubscription;
  StreamSubscription<Either<Failure, List<Statement>>>? _debtorsSubscription;
  StreamSubscription<Either<Failure, int>>? _customersSubscription;
  List<Product>? _lowStock;
  List<Statement>? _debtors;
  int? _customers;
  DateTime? _month;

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
        _lowStock = _runningLow(products);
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
  }

  void refreshDay() {
    final today = _today();
    final current = state;
    final month = _month;
    final newMonth =
        month != null &&
        (today.year != month.year || today.month != month.month);
    if (newMonth && current is! HomeError) _watchCustomers(today);
    if (today == current.today) return;
    emit(switch (current) {
      HomeLoading() => HomeLoading(today: today),
      HomeLoaded() => HomeLoaded(
        today: today,
        debt: current.debt,
        debtors: current.debtors,
        customers: current.customers,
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

  void _fail(Failure failure) {
    _lowStock = null;
    _debtors = null;
    _customers = null;
    emit(HomeError(today: state.today, failure: failure));
  }

  void _emitLoaded() {
    final lowStock = _lowStock;
    final debtors = _debtors;
    final customers = _customers;
    if (lowStock == null || debtors == null || customers == null) return;
    emit(
      HomeLoaded(
        today: state.today,
        debt: debtors.fold(Money.zero, (sum, debtor) => sum + debtor.remaining),
        debtors: debtors.length,
        customers: customers,
        lowStock: lowStock,
      ),
    );
  }

  List<Product> _runningLow(List<Product> products) => [
    for (final product in products)
      if (product.isRunningLow && product.isNegative) product,
    for (final product in products)
      if (product.isRunningLow && !product.isNegative) product,
  ];

  DateTime _today() => _dateOf(now());

  static DateTime _dateOf(DateTime clock) =>
      DateTime(clock.year, clock.month, clock.day);

  @override
  Future<void> close() async {
    await _productsSubscription?.cancel();
    await _debtorsSubscription?.cancel();
    await _customersSubscription?.cancel();
    return super.close();
  }
}
