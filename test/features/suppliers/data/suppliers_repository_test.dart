import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/suppliers/data/suppliers_local_data_source.dart';
import 'package:oil/features/suppliers/data/suppliers_repository.dart';
import 'package:oil/features/suppliers/model/supplier_drafts.dart';

import '../../../support/dependencies.dart';

void main() {
  late AppDatabase db;
  late SuppliersRepository repository;

  setUp(() {
    db = testDatabase();
    repository = SuppliersRepository(local: SuppliersLocalDataSource(db: db));
  });
  tearDown(() => db.close());

  Future<int> addSupplier() async => (await repository.addSupplier(
    SupplierDraft(
      name: 'شركة النيل',
      opening: const Money.pounds(1000),
      owedSince: DateTime(2026, 9, 1),
    ),
  )).getOrElse(() => throw StateError('not added'));

  test('a refused payment is a Left', () async {
    final id = await addSupplier();

    final result = await repository.addPayment(id, const Money.pounds(1001));

    expect(result.isLeft(), isTrue);
  });

  test('watchAccounts emits Right accounts', () async {
    await addSupplier();

    final accounts = (await repository.watchAccounts().first).getOrElse(
      () => throw StateError('failed'),
    );

    expect(accounts.single.remaining, const Money.pounds(1000));
  });
}
