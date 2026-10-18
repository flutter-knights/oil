import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/home/view_model/home_cubit.dart';
import 'package:oil/features/home/view_model/home_state.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/sales/model/costed_sale.dart';
import 'package:oil/features/sales/model/expense.dart';

import '../../../support/debts.dart';
import '../../../support/products.dart';
import '../../../support/sales.dart';

const _failure = DatabaseFailure('x');
final _sep30 = DateTime(2026, 9, 30);
final _oct1 = DateTime(2026, 10, 1);
final _sep26 = DateTime(2026, 9, 26);
final _sep27 = DateTime(2026, 9, 27);
final _aug1 = DateTime(2026, 8);
final _sep1 = DateTime(2026, 9);
final _nov1 = DateTime(2026, 11);

final _castrol = sampleProduct(
  id: 1,
  brand: 'Castrol',
  grade: 'GTX 20W-50',
  sealedQty: 0,
  looseMl: -2000,
);
final _healthy = sampleProduct(id: 2);
final _mobil1 = sampleProduct(
  id: 3,
  brand: 'Mobil 1',
  grade: '0W-20',
  sizeMl: 1000,
  sealedQty: 2,
  looseMl: 0,
  minSealed: 5,
);
final _valvoline = sampleProduct(
  id: 4,
  brand: 'Valvoline',
  grade: '10W-40',
  sealedQty: 2,
  looseMl: 1500,
);
final _shelf = [_castrol, _healthy, _mobil1, _valvoline];

Statement _owes(int id, int pounds) => sampleStatement(
  customer: sampleCustomer(id: id),
  open: [
    sampleDebtInvoice(
      id: 1000 + id,
      total: Money.pounds(pounds),
      paid: Money.zero,
    ),
  ],
  payments: const [],
);
final _owing = [
  _owes(1, 5200),
  _owes(2, 3090),
  _owes(3, 2400),
  _owes(4, 1900),
  _owes(5, 1300),
  _owes(6, 600),
];

HomeLoaded _home(
  DateTime today, {
  int customers = 143,
  Money profit = Money.zero,
  List<Statement>? topDebtors,
  int todaySalesCount = 0,
  Money todayCash = Money.zero,
  Money todayDebt = Money.zero,
  Money monthNet = Money.zero,
  Money lastMonthNet = Money.zero,
}) => HomeLoaded(
  today: today,
  debt: const Money.pounds(14490),
  debtors: 6,
  customers: customers,
  profit: profit,
  lowStock: [_castrol, _mobil1, _valvoline],
  topDebtors: topDebtors ?? _owing.take(3).toList(),
  todaySalesCount: todaySalesCount,
  todayCash: todayCash,
  todayDebt: todayDebt,
  monthNet: monthNet,
  lastMonthNet: lastMonthNet,
);

void main() {
  late MockProductsRepository productsRepository;
  late MockDebtsRepository debtsRepository;
  late MockSalesRepository salesRepository;
  late List<StreamController<Either<Failure, List<Product>>>> productStreams;
  late List<StreamController<Either<Failure, List<Statement>>>> debtorStreams;
  late Map<DateTime, StreamController<Either<Failure, int>>> customerStreams;
  late Map<DateTime, StreamController<Either<Failure, List<CostedSale>>>>
  saleStreams;
  late Map<DateTime, StreamController<Either<Failure, List<Expense>>>>
  expenseStreams;
  late List<StreamController<Object>> opened;
  late DateTime clock;
  late HomeCubit cubit;
  late List<HomeState> states;

  setUp(() {
    productsRepository = MockProductsRepository();
    debtsRepository = MockDebtsRepository();
    salesRepository = MockSalesRepository();
    productStreams = [];
    debtorStreams = [];
    customerStreams = {};
    saleStreams = {};
    expenseStreams = {};
    opened = [];
    when(() => productsRepository.watchAll()).thenAnswer((_) {
      final controller = StreamController<Either<Failure, List<Product>>>();
      productStreams.add(controller);
      opened.add(controller);
      return controller.stream;
    });
    when(() => debtsRepository.watchDebtors()).thenAnswer((_) {
      final controller = StreamController<Either<Failure, List<Statement>>>();
      debtorStreams.add(controller);
      opened.add(controller);
      return controller.stream;
    });
    when(() => salesRepository.watchMonthCustomers(any())).thenAnswer((
      invocation,
    ) {
      final controller = StreamController<Either<Failure, int>>();
      customerStreams[invocation.positionalArguments.single as DateTime] =
          controller;
      opened.add(controller);
      return controller.stream;
    });
    when(() => salesRepository.watchPeriodSales(any(), any())).thenAnswer((
      invocation,
    ) {
      final controller = StreamController<Either<Failure, List<CostedSale>>>();
      saleStreams[invocation.positionalArguments.first as DateTime] =
          controller;
      opened.add(controller);
      return controller.stream;
    });
    when(() => salesRepository.watchPeriodExpenses(any(), any())).thenAnswer((
      invocation,
    ) {
      final controller = StreamController<Either<Failure, List<Expense>>>();
      expenseStreams[invocation.positionalArguments.first as DateTime] =
          controller;
      opened.add(controller);
      return controller.stream;
    });
    clock = DateTime(2026, 9, 25, 15, 40);
    cubit = HomeCubit(
      productsRepository: productsRepository,
      debtsRepository: debtsRepository,
      salesRepository: salesRepository,
      now: () => clock,
    );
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

  Future<void> deliver({
    List<Product>? stock,
    List<Statement>? owing,
    int? count,
    DateTime? month,
    List<CostedSale>? sales,
    List<Expense>? expenses,
    DateTime? day,
  }) async {
    if (stock != null) productStreams.last.add(Right(stock));
    if (owing != null) debtorStreams.last.add(Right(owing));
    if (count != null) {
      customerStreams[month ?? cubit.state.today]!.add(Right(count));
    }
    if (sales != null) saleStreams[day ?? cubit.state.today]!.add(Right(sales));
    if (expenses != null) {
      expenseStreams[day ?? cubit.state.today]!.add(Right(expenses));
    }
    await settle();
  }

  Future<void> fail(String stream) async {
    switch (stream) {
      case 'products':
        productStreams.last.add(const Left(_failure));
      case 'debtors':
        debtorStreams.last.add(const Left(_failure));
      case 'customers':
        customerStreams[cubit.state.today]!.add(const Left(_failure));
      case 'sales':
        saleStreams[cubit.state.today]!.add(const Left(_failure));
      case 'expenses':
        expenseStreams[cubit.state.today]!.add(const Left(_failure));
    }
    await settle();
  }

  Future<void> loadOn(DateTime at) async {
    clock = at;
    cubit.watch();
    await deliver(
      stock: _shelf,
      owing: _owing,
      count: 143,
      sales: const [],
      expenses: const [],
    );
    await deliver(sales: const [], expenses: const [], day: _aug1);
    states.clear();
  }

  HomeLoaded loaded() => cubit.state as HomeLoaded;

  test(
    'starts loading today from the clock, and loads once all seven streams deliver',
    () async {
      expect(cubit.state, HomeLoading(today: sampleToday));

      cubit.watch();
      verify(() => productsRepository.watchAll()).called(1);
      verify(() => debtsRepository.watchDebtors()).called(1);
      verify(() => salesRepository.watchMonthCustomers(sampleToday)).called(1);
      verify(
        () => salesRepository.watchPeriodSales(sampleToday, _sep26),
      ).called(1);
      verify(
        () => salesRepository.watchPeriodExpenses(sampleToday, _sep26),
      ).called(1);
      verify(() => salesRepository.watchPeriodSales(_aug1, _oct1)).called(1);
      verify(() => salesRepository.watchPeriodExpenses(_aug1, _oct1)).called(1);

      await deliver(stock: _shelf);
      await deliver(count: 143);
      await deliver(owing: _owing);
      await deliver(sales: const []);
      await deliver(expenses: const []);
      expect(states, isEmpty);

      await deliver(sales: const [], day: _aug1);
      expect(states, isEmpty);

      await deliver(expenses: const [], day: _aug1);
      expect(states, [_home(sampleToday)]);
    },
  );

  test(
    'today\'s profit is the day\'s sales profit less its expenses, and follows a sale',
    () async {
      await loadOn(DateTime(2026, 9, 25, 15, 40));

      await deliver(sales: [sampleCostedSale()], expenses: [sampleExpense()]);
      expect(loaded().profit, const Money.pounds(50));

      await deliver(
        sales: [
          sampleCostedSale(),
          sampleCostedSale(
            id: 2,
            total: const Money.pounds(700),
            cost: const Money.pounds(820),
          ),
        ],
      );
      expect(loaded().profit, const Money.pounds(-70));
    },
  );

  test(
    'today\'s split counts the day and partitions it by sale type',
    () async {
      await loadOn(DateTime(2026, 9, 25, 15, 40));

      await deliver(
        sales: [
          sampleCostedSale(total: const Money.pounds(400)),
          sampleCostedSale(
            id: 2,
            isDebt: true,
            total: const Money.pounds(950),
            paid: const Money.pounds(300),
          ),
        ],
      );

      expect(
        (loaded().todaySalesCount, loaded().todayCash, loaded().todayDebt),
        (2, const Money.pounds(400), const Money.pounds(950)),
      );
    },
  );

  test(
    'a collection re-delivering the sales stream leaves the split and emits nothing',
    () async {
      await loadOn(DateTime(2026, 9, 25, 15, 40));
      await deliver(sales: [sampleCostedSale(isDebt: true)]);
      final debt = loaded().todayDebt;
      states.clear();

      await deliver(
        sales: [sampleCostedSale(isDebt: true, paid: const Money.pounds(100))],
      );

      expect(states, isEmpty);
      expect(loaded().todayDebt, debt);
    },
  );

  test('the top three debtors are watchDebtors\' first three', () async {
    await loadOn(DateTime(2026, 9, 25, 15, 40));
    expect(loaded().topDebtors, _owing.take(3).toList());

    await deliver(owing: [_owes(9, 100)]);
    expect(loaded().topDebtors, [_owes(9, 100)]);

    states.clear();
    await deliver(owing: [_owing[1], _owing[0], ..._owing.skip(2)]);
    expect(states, hasLength(1));
    expect(loaded().topDebtors, [_owing[1], _owing[0], _owing[2]]);
  });

  test(
    'the month comparison partitions a two-month range at the month start',
    () async {
      await loadOn(DateTime(2026, 9, 25, 15, 40));
      verify(() => salesRepository.watchPeriodSales(_aug1, _oct1)).called(1);
      verify(() => salesRepository.watchPeriodExpenses(_aug1, _oct1)).called(1);

      await deliver(
        day: _aug1,
        sales: [
          sampleCostedSale(
            id: 10,
            createdAt: DateTime(2026, 8, 31, 23, 59, 59),
            total: const Money.pounds(500),
            cost: const Money.pounds(300),
          ),
          sampleCostedSale(
            id: 11,
            createdAt: DateTime(2026, 9),
            total: const Money.pounds(900),
            cost: const Money.pounds(400),
          ),
        ],
        expenses: [
          sampleExpense(
            id: 20,
            spentAt: DateTime(2026, 9),
            amount: const Money.pounds(100),
          ),
          sampleExpense(
            id: 21,
            spentAt: DateTime(2026, 8, 31, 23, 59, 59),
            amount: const Money.pounds(80),
          ),
        ],
      );

      expect(
        (loaded().lastMonthNet, loaded().monthNet),
        (const Money.pounds(120), const Money.pounds(400)),
      );
    },
  );

  test(
    'a new day swaps the day streams and keeps the last profit until both deliver',
    () async {
      await loadOn(DateTime(2026, 9, 25, 15, 40));
      await deliver(sales: [sampleCostedSale()], expenses: [sampleExpense()]);
      states.clear();

      clock = DateTime(2026, 9, 26, 8);
      cubit.refreshDay();
      await settle();

      verify(() => salesRepository.watchPeriodSales(_sep26, _sep27)).called(1);
      verify(
        () => salesRepository.watchPeriodExpenses(_sep26, _sep27),
      ).called(1);
      expect(saleStreams[sampleToday]!.hasListener, isFalse);
      expect(expenseStreams[sampleToday]!.hasListener, isFalse);
      expect(states, [
        _home(
          _sep26,
          profit: const Money.pounds(50),
          todaySalesCount: 1,
          todayCash: const Money.pounds(400),
        ),
      ]);

      await deliver(sales: [sampleCostedSale(total: const Money.pounds(500))]);
      expect(states, hasLength(1));

      await deliver(expenses: const []);
      expect(loaded().profit, const Money.pounds(200));
    },
  );

  test('a new day carries the day debt and both month nets', () async {
    await loadOn(DateTime(2026, 9, 25, 15, 40));
    await deliver(
      sales: [sampleCostedSale(isDebt: true, total: const Money.pounds(950))],
    );
    await deliver(
      day: _aug1,
      sales: [
        sampleCostedSale(
          id: 10,
          createdAt: DateTime(2026, 8, 15),
          total: const Money.pounds(500),
          cost: const Money.pounds(300),
        ),
        sampleCostedSale(
          id: 11,
          createdAt: DateTime(2026, 9, 10),
          total: const Money.pounds(900),
          cost: const Money.pounds(400),
        ),
      ],
    );
    expect(
      loaded(),
      _home(
        sampleToday,
        profit: const Money.pounds(650),
        todaySalesCount: 1,
        todayDebt: const Money.pounds(950),
        monthNet: const Money.pounds(500),
        lastMonthNet: const Money.pounds(200),
      ),
    );
    states.clear();

    clock = DateTime(2026, 9, 26, 7, 30);
    cubit.refreshDay();
    await settle();

    expect(states, [
      _home(
        _sep26,
        profit: const Money.pounds(650),
        todaySalesCount: 1,
        todayDebt: const Money.pounds(950),
        monthNet: const Money.pounds(500),
        lastMonthNet: const Money.pounds(200),
      ),
    ]);
  });

  test('a failure on today\'s sales shows the error', () async {
    await loadOn(DateTime(2026, 9, 25, 15, 40));

    await fail('sales');

    expect(cubit.state, HomeError(today: sampleToday, failure: _failure));
  });

  test(
    'in error a new day subscribes no day stream, and retry subscribes all five',
    () async {
      await loadOn(DateTime(2026, 9, 25, 15, 40));
      await fail('expenses');

      clock = DateTime(2026, 9, 26, 8);
      cubit.refreshDay();

      expect(cubit.state, HomeError(today: _sep26, failure: _failure));
      verifyNever(() => salesRepository.watchPeriodSales(_sep26, _sep27));

      cubit.watch();

      verify(() => productsRepository.watchAll()).called(2);
      verify(() => debtsRepository.watchDebtors()).called(2);
      verify(() => salesRepository.watchMonthCustomers(_sep26)).called(1);
      verify(() => salesRepository.watchPeriodSales(_sep26, _sep27)).called(1);
      verify(
        () => salesRepository.watchPeriodExpenses(_sep26, _sep27),
      ).called(1);
    },
  );

  test(
    'low stock puts the negative first, then the rest in the stream order',
    () async {
      final total = sampleProduct(
        id: 5,
        brand: 'Total',
        grade: 'Quartz 9000 5W-40',
        sealedQty: -1,
        looseMl: 0,
        minSealed: 0,
      );
      final shell = sampleProduct(
        id: 6,
        brand: 'Shell',
        grade: 'Helix HX7 10W-40',
        sealedQty: 3,
        looseMl: 0,
      );
      final noThreshold = sampleProduct(
        id: 7,
        brand: 'Wolf',
        grade: 'Vital Tech 5W-40',
        sealedQty: 0,
        looseMl: 0,
        minSealed: 0,
      );
      final stopped = sampleProduct(
        id: 8,
        brand: 'Motul',
        grade: '8100 5W-30',
        sealedQty: -1,
        stoppedAt: DateTime(2026, 9, 20),
      );
      cubit.watch();

      await deliver(
        stock: [
          _valvoline,
          _healthy,
          total,
          _mobil1,
          shell,
          noThreshold,
          _castrol,
          stopped,
        ],
        owing: _owing,
        count: 143,
        sales: const [],
        expenses: const [],
      );
      await deliver(sales: const [], expenses: const [], day: _aug1);

      expect(loaded().lowStock, [total, _castrol, _valvoline, _mobil1, shell]);
    },
  );

  test(
    'low stock keeps the stream order within both groups past 32 products',
    () async {
      final stock = [
        for (var id = 1; id <= 48; id++)
          sampleProduct(id: id, sealedQty: id % 3 == 0 ? -1 : 1),
      ];
      cubit.watch();

      await deliver(
        stock: stock,
        owing: _owing,
        count: 143,
        sales: const [],
        expenses: const [],
      );
      await deliver(sales: const [], expenses: const [], day: _aug1);

      expect(loaded().lowStock, [
        ...stock.where((product) => product.id % 3 == 0),
        ...stock.where((product) => product.id % 3 != 0),
      ]);
    },
  );

  test(
    'a sale, a stop and the last debtor paying off update home live',
    () async {
      final stoppedValvoline = sampleProduct(
        id: 4,
        brand: 'Valvoline',
        grade: '10W-40',
        sealedQty: 2,
        looseMl: 1500,
        stoppedAt: sampleToday,
      );
      cubit.watch();
      await deliver(
        stock: _shelf,
        owing: _owing,
        count: 143,
        sales: const [],
        expenses: const [],
      );
      await deliver(sales: const [], expenses: const [], day: _aug1);

      await deliver(
        stock: [_castrol, _healthy, _mobil1, stoppedValvoline],
        owing: [_owing[1]],
        count: 144,
      );
      expect(
        cubit.state,
        HomeLoaded(
          today: sampleToday,
          debt: const Money.pounds(3090),
          debtors: 1,
          customers: 144,
          profit: Money.zero,
          lowStock: [_castrol, _mobil1],
          topDebtors: [_owing[1]],
          todaySalesCount: 0,
          todayCash: Money.zero,
          todayDebt: Money.zero,
          monthNet: Money.zero,
          lastMonthNet: Money.zero,
        ),
      );

      await deliver(owing: const []);
      expect(
        cubit.state,
        HomeLoaded(
          today: sampleToday,
          debt: Money.zero,
          debtors: 0,
          customers: 144,
          profit: Money.zero,
          lowStock: [_castrol, _mobil1],
          topDebtors: const [],
          todaySalesCount: 0,
          todayCash: Money.zero,
          todayDebt: Money.zero,
          monthNet: Money.zero,
          lastMonthNet: Money.zero,
        ),
      );
    },
  );

  for (final stream in ['products', 'debtors', 'customers']) {
    test(
      'a failure on the $stream stream shows the error, and the other two keep it',
      () async {
        cubit.watch();
        await deliver(stock: _shelf, owing: _owing, count: 143);

        await fail(stream);
        expect(cubit.state, HomeError(today: sampleToday, failure: _failure));

        await deliver(
          stock: stream == 'products' ? null : _shelf,
          owing: stream == 'debtors' ? null : _owing,
          count: stream == 'customers' ? null : 144,
        );
        expect(cubit.state, HomeError(today: sampleToday, failure: _failure));
      },
    );
  }

  test(
    'retry shows loading, swaps all seven subscriptions and loads again',
    () async {
      cubit.watch();
      await fail('debtors');
      await deliver(stock: _shelf, count: 143);
      final failed = [
        productStreams.single,
        debtorStreams.single,
        customerStreams[sampleToday]!,
        saleStreams[sampleToday]!,
        expenseStreams[sampleToday]!,
        saleStreams[_aug1]!,
        expenseStreams[_aug1]!,
      ];

      cubit.watch();

      expect(cubit.state, HomeLoading(today: sampleToday));
      for (final controller in failed) {
        expect(controller.hasListener, isFalse);
      }
      await deliver(stock: _shelf, owing: _owing);
      expect(cubit.state, HomeLoading(today: sampleToday));
      await deliver(count: 143, sales: const [], expenses: const []);
      await deliver(sales: const [], expenses: const [], day: _aug1);
      expect(cubit.state, _home(sampleToday));
    },
  );

  test('refreshing on the same day changes nothing', () async {
    await loadOn(DateTime(2026, 9, 25, 15, 40));

    clock = DateTime(2026, 9, 25, 23, 59, 59);
    cubit.refreshDay();
    await settle();

    expect(states, isEmpty);
    verify(() => salesRepository.watchMonthCustomers(any())).called(1);
    verify(() => salesRepository.watchPeriodSales(any(), any())).called(2);
    verify(() => salesRepository.watchPeriodExpenses(any(), any())).called(2);
  });

  test(
    'a new day in the month moves today and keeps every subscription but the day\'s',
    () async {
      await loadOn(DateTime(2026, 9, 25, 15, 40));
      final lowStock = loaded().lowStock;
      final topDebtors = loaded().topDebtors;

      clock = DateTime(2026, 9, 26, 7, 30);
      cubit.refreshDay();
      await settle();

      expect(states, [_home(DateTime(2026, 9, 26))]);
      expect(loaded().lowStock, same(lowStock));
      expect(loaded().topDebtors, same(topDebtors));
      verify(() => salesRepository.watchMonthCustomers(any())).called(1);
      verify(() => salesRepository.watchPeriodSales(_aug1, _oct1)).called(1);
      expect(customerStreams[sampleToday]!.hasListener, isTrue);
      expect(saleStreams[_aug1]!.hasListener, isTrue);
      expect(expenseStreams[_aug1]!.hasListener, isTrue);
    },
  );

  test(
    'a new month keeps the count on screen until October delivers its own',
    () async {
      await loadOn(DateTime(2026, 9, 30, 21, 15));
      final september = customerStreams[_sep30]!;

      clock = DateTime(2026, 10, 1, 8);
      cubit.refreshDay();

      verify(() => salesRepository.watchMonthCustomers(_oct1)).called(1);
      expect(september.hasListener, isFalse);
      expect(productStreams.single.hasListener, isTrue);
      expect(debtorStreams.single.hasListener, isTrue);

      await deliver(count: 150, month: _sep30);
      await deliver(sales: const [], expenses: const [], day: _sep1);
      await deliver(
        count: 4,
        month: _oct1,
        sales: const [],
        expenses: const [],
      );

      expect(states, [_home(_oct1), _home(_oct1, customers: 4)]);
    },
  );

  test(
    'a new month re-subscribes both month streams and keeps the last figures until October delivers',
    () async {
      await loadOn(DateTime(2026, 9, 30, 21, 15));

      clock = DateTime(2026, 10, 1, 8);
      cubit.refreshDay();
      await settle();

      verify(() => salesRepository.watchPeriodSales(_sep1, _nov1)).called(1);
      verify(() => salesRepository.watchPeriodExpenses(_sep1, _nov1)).called(1);
      expect(saleStreams[_aug1]!.hasListener, isFalse);
      expect(expenseStreams[_aug1]!.hasListener, isFalse);
      expect(states, [_home(_oct1)]);
    },
  );

  test('a new month clears the held month lists so none goes stale', () async {
    await loadOn(DateTime(2026, 9, 30, 21, 15));
    await deliver(
      day: _aug1,
      sales: [
        sampleCostedSale(
          id: 11,
          createdAt: DateTime(2026, 9, 10),
          total: const Money.pounds(900),
          cost: const Money.pounds(400),
        ),
      ],
    );
    expect(loaded().monthNet, const Money.pounds(500));

    clock = DateTime(2026, 10, 1, 8);
    cubit.refreshDay();
    await settle();
    states.clear();

    await deliver(sales: const [], expenses: const [], day: _oct1);
    await deliver(sales: const [], day: _sep1);
    expect(states, isEmpty);

    await deliver(expenses: const [], day: _sep1);
    expect(
      (loaded().monthNet, loaded().lastMonthNet),
      (Money.zero, Money.zero),
    );
  });

  test('a new month before any count arrives loads on October\'s', () async {
    clock = DateTime(2026, 9, 30, 21, 15);
    cubit.watch();
    await deliver(stock: _shelf, owing: _owing);

    clock = DateTime(2026, 10, 1, 8);
    cubit.refreshDay();

    expect(cubit.state, HomeLoading(today: _oct1));
    expect(customerStreams[_sep30]!.hasListener, isFalse);

    await deliver(count: 4, sales: const [], expenses: const []);
    await deliver(sales: const [], expenses: const [], day: _sep1);
    expect(cubit.state, _home(_oct1, customers: 4));
  });

  test(
    'a new month on the error moves today only, and retry watches October',
    () async {
      clock = DateTime(2026, 9, 30, 21, 15);
      cubit.watch();
      await fail('products');

      clock = DateTime(2026, 10, 1, 8);
      cubit.refreshDay();

      expect(cubit.state, HomeError(today: _oct1, failure: _failure));
      verifyNever(() => salesRepository.watchMonthCustomers(_oct1));

      cubit.watch();

      expect(cubit.state, HomeLoading(today: _oct1));
      verify(() => salesRepository.watchMonthCustomers(_oct1)).called(1);
    },
  );

  test(
    'an error that crossed midnight never loads on the old day, only on retry',
    () async {
      clock = DateTime(2026, 9, 30, 21, 15);
      cubit.watch();
      await fail('products');
      clock = DateTime(2026, 10, 1, 8);
      cubit.refreshDay();

      await deliver(
        stock: _shelf,
        owing: _owing,
        count: 150,
        month: _sep30,
        sales: [sampleCostedSale()],
        expenses: const [],
        day: _sep30,
      );
      expect(cubit.state, HomeError(today: _oct1, failure: _failure));

      cubit.watch();
      await deliver(
        stock: _shelf,
        owing: _owing,
        count: 4,
        sales: const [],
        expenses: const [],
      );
      await deliver(sales: const [], expenses: const [], day: _sep1);
      expect(cubit.state, _home(_oct1, customers: 4));
    },
  );

  test(
    'a failing month stream shows the error, and retry re-subscribes all seven',
    () async {
      await loadOn(DateTime(2026, 9, 25, 15, 40));

      saleStreams[_aug1]!.add(const Left(_failure));
      await settle();
      expect(cubit.state, HomeError(today: sampleToday, failure: _failure));

      cubit.watch();

      verify(() => productsRepository.watchAll()).called(2);
      verify(() => debtsRepository.watchDebtors()).called(2);
      verify(() => salesRepository.watchMonthCustomers(sampleToday)).called(2);
      verify(
        () => salesRepository.watchPeriodSales(sampleToday, _sep26),
      ).called(2);
      verify(
        () => salesRepository.watchPeriodExpenses(sampleToday, _sep26),
      ).called(2);
      verify(() => salesRepository.watchPeriodSales(_aug1, _oct1)).called(2);
      verify(() => salesRepository.watchPeriodExpenses(_aug1, _oct1)).called(2);
    },
  );

  test('a failing month expense stream shows the error', () async {
    await loadOn(DateTime(2026, 9, 25, 15, 40));

    expenseStreams[_aug1]!.add(const Left(_failure));
    await settle();

    expect(cubit.state, HomeError(today: sampleToday, failure: _failure));
  });

  test('close cancels all seven subscriptions', () async {
    cubit.watch();
    await cubit.close();

    expect(productStreams.single.hasListener, isFalse);
    expect(debtorStreams.single.hasListener, isFalse);
    expect(customerStreams[sampleToday]!.hasListener, isFalse);
    expect(saleStreams[sampleToday]!.hasListener, isFalse);
    expect(expenseStreams[sampleToday]!.hasListener, isFalse);
    expect(saleStreams[_aug1]!.hasListener, isFalse);
    expect(expenseStreams[_aug1]!.hasListener, isFalse);
  });
}
