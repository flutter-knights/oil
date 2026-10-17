import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/export/data/export_local_data_source.dart';
import 'package:oil/features/export/data/export_repository.dart';
import 'package:oil/features/export/model/export_data.dart';
import 'package:oil/features/sales/model/profit.dart';
import 'package:sqlite3/common.dart' show SqliteException;

import '../../../support/sales.dart';

class _MockSource extends Mock implements ExportLocalDataSource {}

final _september = DateTime(2026, 9);

final _sales = [
  sampleCostedSale(id: 2, createdAt: DateTime(2026, 9, 25, 15, 40)),
  sampleCostedSale(isDebt: true, paid: const Money.pounds(100)),
];

final _expenses = [sampleExpense()];

final _sqlite = SqliteException(
  extendedResultCode: 11,
  message: 'database disk image is malformed',
);

Matcher _failed<T>() => isA<Left<Failure, T>>().having(
  (left) => left.fold((failure) => failure, (_) => null),
  'failure',
  isA<DatabaseFailure>(),
);

void main() {
  late _MockSource source;
  late ExportRepository repository;

  setUp(() {
    source = _MockSource();
    repository = ExportRepository(local: source);
  });

  test('getSales wraps the month\'s sales or returns a failure', () async {
    when(() => source.getSales(_september)).thenAnswer((_) async => _sales);

    expect(
      await repository.getSales(_september),
      Right<Failure, SalesExport>(
        SalesExport(month: _september, sales: _sales),
      ),
    );

    when(() => source.getSales(_september)).thenThrow(_sqlite);

    expect(await repository.getSales(_september), _failed<SalesExport>());
  });

  test('getProfits joins the month\'s sales and expenses', () async {
    when(() => source.getSales(_september)).thenAnswer((_) async => _sales);
    when(
      () => source.getExpenses(_september),
    ).thenAnswer((_) async => _expenses);

    expect(
      await repository.getProfits(_september),
      Right<Failure, ProfitsExport>(
        ProfitsExport(
          month: _september,
          profit: Profit(sales: _sales, expenses: _expenses),
        ),
      ),
    );
  });

  test('getProfits fails when either read fails', () async {
    when(() => source.getSales(_september)).thenThrow(_sqlite);
    when(
      () => source.getExpenses(_september),
    ).thenAnswer((_) async => _expenses);

    expect(await repository.getProfits(_september), _failed<ProfitsExport>());

    when(() => source.getSales(_september)).thenAnswer((_) async => _sales);
    when(() => source.getExpenses(_september)).thenThrow(_sqlite);

    expect(await repository.getProfits(_september), _failed<ProfitsExport>());
  });
}
