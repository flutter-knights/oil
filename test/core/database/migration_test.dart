import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:sqlite3/sqlite3.dart' as raw;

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
      expect(version, 2);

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
              saleId: 1,
              remindOn: DateTime(2027, 3, 1),
            ),
          );
      final reminder = await db.select(db.reminders).getSingle();
      expect(reminder.saleId, 1);
      expect(reminder.sentAt, isNull);
      expect(reminder.clearedBy, isNull);
    },
  );

  test('a fresh database is created at 2 with reminders', () async {
    final db = AppDatabase(NativeDatabase(File('${dir.path}/fresh.sqlite')));
    addTearDown(db.close);

    final version = await db
        .customSelect('PRAGMA user_version')
        .map((row) => row.read<int>('user_version'))
        .getSingle();
    expect(version, 2);
    expect(await db.select(db.reminders).get(), isEmpty);
    expect(await db.select(db.settings).getSingle(), isNotNull);
  });
}
