import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:sqlite3/sqlite3.dart' as raw;

import '../../support/sales.dart';

const _supplierTables = [
  'suppliers',
  'supplier_invoices',
  'supplier_payments',
  'supplier_allocations',
];

Future<void> _expectSupplierTables(AppDatabase db) async {
  for (final table in _supplierTables) {
    final count = await db
        .customSelect('SELECT count(*) AS n FROM $table')
        .getSingle();
    expect(count.read<int>('n'), 0, reason: table);
  }
  final index = await db
      .customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'index' "
        "AND name = 'supplier_allocations_invoice_id'",
      )
      .get();
  expect(index, hasLength(1));
}

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('oil_migration'));
  tearDown(() => dir.deleteSync(recursive: true));

  test(
    'a schema 1 database keeps every row and gains an empty reminders table',
    () async {
      final file = File('${dir.path}/oil.sqlite');
      final old = raw.sqlite3.open(file.path)
        ..execute(File('test/fixtures/schema_v1.sql').readAsStringSync())
        ..execute('PRAGMA user_version = 1')
        ..execute(
          "INSERT INTO products (id, brand, grade, size_ml, sale_mode, cost, "
          "sealed_qty, loose_ml, min_sealed, barcode) "
          "VALUES (1, 'Mobil', '5W-30', 4000, 'both', 82000, 12, 2500, 3, '6221')",
        )
        ..execute("INSERT INTO customers (id, name) VALUES (1, 'محمد فتحي')")
        ..execute(
          "INSERT INTO sales (id, customer_id, created_at, total, is_debt, plate) "
          "VALUES (1, 1, 1790000000, 309000, 1, 'أ ب ج 123')",
        )
        ..execute(
          "INSERT INTO sale_lines (id, sale_id, product_id, unit, qty, "
          "list_price, unit_price, cost_snapshot) "
          "VALUES (1, 1, 1, 'whole', 2, 95000, 90000, 82000)",
        )
        ..execute(
          "INSERT INTO payments (id, customer_id, amount, created_at, source) "
          "VALUES (1, 1, 100000, 1790000000, 'sale')",
        )
        ..execute(
          "INSERT INTO payment_allocations (id, payment_id, sale_id, amount) "
          "VALUES (1, 1, 1, 100000)",
        )
        ..execute(
          "INSERT INTO expenses (id, spent_at, amount, title) "
          "VALUES (1, 1790000000, 5000, 'شاي')",
        )
        ..execute(
          "INSERT INTO settings (id, shop_name) VALUES (1, 'محل الجنزوري')",
        );
      old.close();

      final db = AppDatabase(NativeDatabase(file));
      addTearDown(db.close);

      final version = await db
          .customSelect('PRAGMA user_version')
          .map((row) => row.read<int>('user_version'))
          .getSingle();
      expect(version, 3);

      expect((await db.select(db.products).getSingle()).barcode, '6221');
      expect((await db.select(db.customers).getSingle()).name, 'محمد فتحي');
      expect((await db.select(db.sales).getSingle()).total, 309000);
      expect((await db.select(db.saleLines).getSingle()).unitPrice, 90000);
      expect((await db.select(db.payments).getSingle()).amount, 100000);
      expect((await db.select(db.paymentAllocations).getSingle()).saleId, 1);
      expect((await db.select(db.expenses).getSingle()).title, 'شاي');
      expect(
        (await db.select(db.settings).getSingle()).shopName,
        'محل الجنزوري',
      );

      expect(await db.select(db.reminders).get(), isEmpty);
      await db
          .into(db.reminders)
          .insert(
            RemindersCompanion.insert(
              saleId: const Value(1),
              customerId: 1,
              changedOn: DateTime(2026, 3, 10),
              remindOn: DateTime(2027, 3, 1),
            ),
          );
      final reminder = await db.select(db.reminders).getSingle();
      expect(reminder.saleId, 1);
      expect(reminder.sentAt, isNull);
      expect(reminder.clearedBy, isNull);
      expect(reminder.kind, 'engine');
      await _expectSupplierTables(db);
    },
  );

  test(
    'a schema 2 database keeps each reminder, filled from its sale',
    () async {
      final file = File('${dir.path}/oil.sqlite');
      final old = raw.sqlite3.open(file.path)
        ..execute(File('test/fixtures/schema_v2.sql').readAsStringSync())
        ..execute('PRAGMA user_version = 2');
      final counts = {
        for (final table in [
          'products',
          'customers',
          'sales',
          'sale_lines',
          'payments',
          'payment_allocations',
          'expenses',
          'settings',
        ])
          table: old.select('SELECT count(*) AS n FROM $table').single['n'],
      };
      old.close();

      final db = AppDatabase(NativeDatabase(file));
      addTearDown(db.close);

      final version = await db
          .customSelect('PRAGMA user_version')
          .map((row) => row.read<int>('user_version'))
          .getSingle();
      expect(version, 3);

      await expectSchemaTwoReminders(db);

      for (final MapEntry(key: table, value: count) in counts.entries) {
        final now = await db
            .customSelect('SELECT count(*) AS n FROM $table')
            .getSingle();
        expect(now.read<int>('n'), count, reason: table);
      }
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);

      RemindersCompanion onSale2(String kind) => RemindersCompanion.insert(
        saleId: const Value(2),
        customerId: 1,
        kind: Value(kind),
        changedOn: DateTime(2026, 11, 20),
        remindOn: DateTime(2027, 11, 20),
      );
      await db.into(db.reminders).insert(onSale2('gearbox'));
      await expectLater(
        db.into(db.reminders).insert(onSale2('engine')),
        throwsA(isA<raw.SqliteException>()),
      );
      await expectLater(
        db.into(db.reminders).insert(onSale2('brake')),
        throwsA(isA<raw.SqliteException>()),
      );
      await _expectSupplierTables(db);
    },
  );

  test('a fresh database is created at 3 with reminders', () async {
    final db = AppDatabase(NativeDatabase(File('${dir.path}/fresh.sqlite')));
    addTearDown(db.close);

    final version = await db
        .customSelect('PRAGMA user_version')
        .map((row) => row.read<int>('user_version'))
        .getSingle();
    expect(version, 3);
    expect(await db.select(db.reminders).get(), isEmpty);
    expect(await db.select(db.settings).getSingle(), isNotNull);
    await _expectSupplierTables(db);
  });

  test(
    'supplier tables refuse a zero total, a zero amount and an unknown source',
    () async {
      final db = AppDatabase(NativeDatabase(File('${dir.path}/fresh.sqlite')));
      addTearDown(db.close);
      final supplier = await db
          .into(db.suppliers)
          .insert(SuppliersCompanion.insert(name: 'شركة النيل'));
      final at = DateTime(2026, 12, 13, 10);

      await expectLater(
        db
            .into(db.supplierInvoices)
            .insert(
              SupplierInvoicesCompanion.insert(
                supplierId: supplier,
                createdAt: at,
                total: 0,
              ),
            ),
        throwsA(isA<raw.SqliteException>()),
      );
      await expectLater(
        db
            .into(db.supplierPayments)
            .insert(
              SupplierPaymentsCompanion.insert(
                supplierId: supplier,
                amount: 100000,
                createdAt: at,
                source: 'sale',
              ),
            ),
        throwsA(isA<raw.SqliteException>()),
      );

      final invoice = await db
          .into(db.supplierInvoices)
          .insert(
            SupplierInvoicesCompanion.insert(
              supplierId: supplier,
              createdAt: at,
              total: 100000,
            ),
          );
      final payment = await db
          .into(db.supplierPayments)
          .insert(
            SupplierPaymentsCompanion.insert(
              supplierId: supplier,
              amount: 100000,
              createdAt: at,
              source: 'invoice',
            ),
          );
      await expectLater(
        db
            .into(db.supplierAllocations)
            .insert(
              SupplierAllocationsCompanion.insert(
                paymentId: payment,
                invoiceId: invoice,
                amount: 0,
              ),
            ),
        throwsA(isA<raw.SqliteException>()),
      );
    },
  );
}
