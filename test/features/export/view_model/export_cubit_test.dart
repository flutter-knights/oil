import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/export/model/export_data.dart';
import 'package:oil/features/export/model/export_kind.dart';
import 'package:oil/features/export/view_model/export_cubit.dart';
import 'package:oil/features/export/view_model/export_state.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/sales/model/profit.dart';

import '../../../support/debts.dart';
import '../../../support/products.dart';
import '../../../support/sales.dart';

const _failure = DatabaseFailure('x');
final _today = DateTime(2026, 9, 25);
final _september = DateTime(2026, 9);
final _october = DateTime(2026, 10);

final _low = sampleProduct(
  id: 1,
  brand: 'Valvoline',
  grade: '10W-40',
  sealedQty: 2,
  looseMl: 1500,
);
final _healthy = sampleProduct(id: 2);
final _stopped = sampleProduct(
  id: 3,
  brand: 'Total',
  sealedQty: 1,
  stoppedAt: DateTime(2026, 9, 1),
);
final _negative = sampleProduct(
  id: 4,
  brand: 'Castrol',
  grade: 'GTX 20W-50',
  sealedQty: 0,
  looseMl: -2000,
);
final _shelf = [_low, _healthy, _stopped, _negative];

final _statements = [
  sampleStatement(),
  sampleStatement(
    customer: sampleCustomer(id: 3, name: 'كريم'),
    open: const [],
    payments: const [],
  ),
];

final _sold = [sampleCostedSale()];
final _profit = Profit(sales: _sold, expenses: [sampleExpense()]);
final _sales = SalesExport(month: _september, sales: _sold);
final _profits = ProfitsExport(month: _september, profit: _profit);

ExportState _inProgress(ExportKind kind) =>
    ExportState(status: ExportStatus.inProgress, kind: kind);

ExportState _ready(ExportKind kind, ExportData data) =>
    ExportState(status: ExportStatus.ready, kind: kind, data: data);

ExportState _failed(ExportKind kind) =>
    ExportState(status: ExportStatus.failed, kind: kind, failure: _failure);

void main() {
  late MockSalesRepository salesRepository;
  late MockProductsRepository productsRepository;
  late MockDebtsRepository debtsRepository;
  late DateTime clock;
  late ExportCubit cubit;
  late List<ExportState> states;

  setUp(() {
    salesRepository = MockSalesRepository();
    productsRepository = MockProductsRepository();
    debtsRepository = MockDebtsRepository();
    when(
      () => productsRepository.getAll(),
    ).thenAnswer((_) async => Right(_shelf));
    when(
      () => debtsRepository.getStatements(),
    ).thenAnswer((_) async => Right(_statements));
    when(
      () => salesRepository.getPeriodSales(_september, _october),
    ).thenAnswer((_) async => Right(_sold));
    when(
      () => salesRepository.getProfit(_september, _october),
    ).thenAnswer((_) async => Right(_profit));
    clock = DateTime(2026, 9, 25, 15, 40);
    cubit = ExportCubit(
      salesRepository: salesRepository,
      productsRepository: productsRepository,
      debtsRepository: debtsRepository,
      now: () => clock,
    );
    states = [];
    cubit.stream.listen(states.add);
  });

  tearDown(() => cubit.close());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  void failAll() {
    when(
      () => productsRepository.getAll(),
    ).thenAnswer((_) async => const Left(_failure));
    when(
      () => debtsRepository.getStatements(),
    ).thenAnswer((_) async => const Left(_failure));
    when(
      () => salesRepository.getPeriodSales(_september, _october),
    ).thenAnswer((_) async => const Left(_failure));
    when(
      () => salesRepository.getProfit(_september, _october),
    ).thenAnswer((_) async => const Left(_failure));
  }

  test('starts idle; inProgress and ready are busy, idle and failed not', () {
    expect(cubit.state, const ExportState());
    expect(
      [
        for (final status in ExportStatus.values)
          ExportState(status: status).isBusy,
      ],
      [false, true, true, false],
    );
  });

  test('stock exports today\'s products without the stopped one', () async {
    await cubit.export(ExportKind.stock);
    await settle();

    expect(states, [
      _inProgress(ExportKind.stock),
      _ready(
        ExportKind.stock,
        StockExport(day: _today, products: [_low, _healthy, _negative]),
      ),
    ]);
  });

  test('shortages export the running-low products, negatives first', () async {
    await cubit.export(ExportKind.shortages);
    await settle();

    expect(states, [
      _inProgress(ExportKind.shortages),
      _ready(
        ExportKind.shortages,
        ShortagesExport(day: _today, products: [_negative, _low]),
      ),
    ]);
  });

  test('stock and shortages leave out used oil', () async {
    when(() => productsRepository.getAll()).thenAnswer(
      (_) async => Right([_healthy, sampleUsedOil(id: 5, minSealed: 3)]),
    );

    await cubit.export(ExportKind.stock);
    cubit.done();
    await cubit.export(ExportKind.shortages);
    await settle();

    expect(states, [
      _inProgress(ExportKind.stock),
      _ready(ExportKind.stock, StockExport(day: _today, products: [_healthy])),
      const ExportState(),
      _inProgress(ExportKind.shortages),
      _ready(
        ExportKind.shortages,
        ShortagesExport(day: _today, products: const []),
      ),
    ]);
  });

  test('customers export every statement', () async {
    await cubit.export(ExportKind.customers);
    await settle();

    expect(states, [
      _inProgress(ExportKind.customers),
      _ready(
        ExportKind.customers,
        CustomersExport(day: _today, customers: _statements),
      ),
    ]);
  });

  test('sales and profits read the clock\'s month', () async {
    await cubit.export(ExportKind.sales);
    cubit.done();
    await cubit.export(ExportKind.profits);
    await settle();

    verify(
      () => salesRepository.getPeriodSales(_september, _october),
    ).called(1);
    verify(() => salesRepository.getProfit(_september, _october)).called(1);
    expect(states, [
      _inProgress(ExportKind.sales),
      _ready(ExportKind.sales, _sales),
      const ExportState(),
      _inProgress(ExportKind.profits),
      _ready(ExportKind.profits, _profits),
    ]);
  });

  test('the 1st reads the new month, the 31st of December its own', () async {
    final november = DateTime(2026, 11);
    final december = DateTime(2026, 12);
    final january = DateTime(2027);
    when(
      () => salesRepository.getProfit(_october, november),
    ).thenAnswer((_) async => const Left(_failure));
    when(
      () => salesRepository.getPeriodSales(december, january),
    ).thenAnswer((_) async => const Left(_failure));

    clock = DateTime(2026, 10, 1);
    await cubit.export(ExportKind.profits);
    clock = DateTime(2026, 12, 31, 23, 59, 59);
    await cubit.export(ExportKind.sales);

    verify(() => salesRepository.getProfit(_october, november)).called(1);
    verify(() => salesRepository.getPeriodSales(december, january)).called(1);
  });

  test('a failed read fails with its failure, whatever the kind', () async {
    failAll();

    for (final kind in ExportKind.values) {
      await cubit.export(kind);

      expect(cubit.state, _failed(kind), reason: kind.name);
    }
  });

  test('a second export while busy reads nothing', () async {
    final reading = Completer<Either<Failure, List<Product>>>();
    when(() => productsRepository.getAll()).thenAnswer((_) => reading.future);

    final first = cubit.export(ExportKind.stock);
    await cubit.export(ExportKind.shortages);
    reading.complete(Right(_shelf));
    await first;
    await cubit.export(ExportKind.customers);
    await settle();

    verify(() => productsRepository.getAll()).called(1);
    verifyNever(() => debtsRepository.getStatements());
    expect(states, [
      _inProgress(ExportKind.stock),
      _ready(
        ExportKind.stock,
        StockExport(day: _today, products: [_low, _healthy, _negative]),
      ),
    ]);
  });

  test('done returns to idle, and the next export runs', () async {
    await cubit.export(ExportKind.stock);
    cubit.done();

    expect(cubit.state, const ExportState());
    expect(cubit.state.isBusy, isFalse);

    await cubit.export(ExportKind.stock);

    verify(() => productsRepository.getAll()).called(2);
    expect(cubit.state.status, ExportStatus.ready);
  });

  test('a repeated failure passes through inProgress again', () async {
    failAll();

    await cubit.export(ExportKind.stock);
    await cubit.export(ExportKind.stock);
    await settle();

    expect(states, [
      _inProgress(ExportKind.stock),
      _failed(ExportKind.stock),
      _inProgress(ExportKind.stock),
      _failed(ExportKind.stock),
    ]);
  });

  test('a read that lands after close emits nothing', () async {
    final reading = Completer<Either<Failure, List<Statement>>>();
    when(
      () => debtsRepository.getStatements(),
    ).thenAnswer((_) => reading.future);

    final exporting = cubit.export(ExportKind.customers);
    await cubit.close();
    reading.complete(Right(_statements));
    await exporting;

    expect(states, [_inProgress(ExportKind.customers)]);
    expect(cubit.state, _inProgress(ExportKind.customers));
  });
}
