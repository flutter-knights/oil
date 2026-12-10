import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/data/debts_local_data_source.dart';
import 'package:oil/features/products/data/products_local_data_source.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
import 'package:oil/features/sales/model/opening_debt_draft.dart';

import '../../../support/dependencies.dart';
import '../../../support/products.dart';
import '../../../support/sales.dart';

void main() {
  late AppDatabase db;
  late SalesLocalDataSource sales;
  late DebtsLocalDataSource debts;

  setUp(() {
    db = testDatabase();
    sales = SalesLocalDataSource(db: db);
    debts = DebtsLocalDataSource(db: db);
  });
  tearDown(() => db.close());

  test('an invoice’s owed is what 06 and 07 say the customer owes', () async {
    final products = ProductsLocalDataSource(db: db);
    final productId = await products.add(sampleDraft());
    final product = (await products.getAll()).singleWhere(
      (each) => each.id == productId,
    );
    final first = await sales.add(
      sampleSaleDraft(
        isDebt: true,
        plate: 'ن ص ق 7310',
        paidNow: const Money.pounds(500),
        lines: [sampleLine(product: product)],
      ),
    );
    final customer = (await db.select(db.customers).getSingle()).id;
    final second = await sales.add(
      sampleSaleDraft(
        customerId: customer,
        isDebt: true,
        plate: 'ن ص ق 7310',
        lines: [sampleLine(product: product, qty: 1)],
      ),
    );
    final voided = await sales.add(
      sampleSaleDraft(
        customerId: customer,
        isDebt: true,
        plate: 'ن ص ق 7310',
        lines: [sampleLine(product: product)],
      ),
    );
    await sales.addOpeningDebt(
      OpeningDebtDraft(
        customerId: customer,
        customerName: 'محمد فتحي',
        amount: const Money.pounds(1500),
        owedSince: DateTime(2026, 9, 1),
      ),
    );
    await debts.addCollection(customer, const Money.pounds(700));
    await debts.addCollection(customer, const Money.pounds(300));
    final kept = await db.select(db.payments).get();
    await debts.voidCollection(kept.last.id);
    await sales.voidSale(voided);

    final statement = await debts.watchStatement(customer).first;

    expect(statement.remaining.isZero, isFalse);
    for (final id in [first, second]) {
      expect((await sales.getInvoice(id)).owed, statement.remaining);
    }
  });
}
