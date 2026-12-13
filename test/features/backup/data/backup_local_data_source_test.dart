import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart'
    show TableStatements, Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/backup/data/backup_local_data_source.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

import '../../../support/sales.dart';

Future<int> _addCustomer(AppDatabase database, String name) => database
    .into(database.customers)
    .insert(CustomersCompanion.insert(name: name));

Future<int> _addSale(
  AppDatabase database,
  int customerId, {
  bool isDebt = false,
}) => database
    .into(database.sales)
    .insert(
      SalesCompanion.insert(
        customerId: customerId,
        createdAt: DateTime(2026, 10, 9, 10),
        total: 95000,
        isDebt: isDebt,
        plate: Value(isDebt ? 'س ب ع 2190' : null),
      ),
    );

Future<void> _seed(AppDatabase database) async {
  final product = await database
      .into(database.products)
      .insert(
        ProductsCompanion.insert(
          brand: 'Mobil',
          grade: '5W-30',
          sizeMl: 4000,
          saleMode: 'both',
          cost: 82000,
          wholePrice: const Value(95000),
          literPrice: const Value(26000),
          sealedQty: 12,
          looseMl: 2500,
          minSealed: 3,
          barcode: const Value('6221234567890'),
        ),
      );
  final customer = await _addCustomer(database, 'محمد');
  final debt = await _addSale(database, customer, isDebt: true);
  final cash = await _addSale(database, customer);
  for (final sale in [debt, cash]) {
    await database
        .into(database.saleLines)
        .insert(
          SaleLinesCompanion.insert(
            saleId: sale,
            productId: product,
            unit: 'whole',
            qty: 1,
            listPrice: 95000,
            unitPrice: 95000,
            costSnapshot: 82000,
          ),
        );
  }
  final payment = await database
      .into(database.payments)
      .insert(
        PaymentsCompanion.insert(
          customerId: customer,
          amount: 40000,
          createdAt: DateTime(2026, 10, 9, 12),
          source: 'collection',
        ),
      );
  await database
      .into(database.paymentAllocations)
      .insert(
        PaymentAllocationsCompanion.insert(
          paymentId: payment,
          saleId: debt,
          amount: 40000,
        ),
      );
  await database
      .into(database.expenses)
      .insert(
        ExpensesCompanion.insert(
          spentAt: DateTime(2026, 10, 9, 13),
          amount: 5000,
          title: const Value('شاي'),
        ),
      );
  await database
      .update(database.settings)
      .write(
        const SettingsCompanion(
          shopName: Value('زيوت التحرير'),
          shopPhone: Value('01000000000'),
          defaultMinSealed: Value(5),
        ),
      );
}

Future<Map<String, List<Map<String, Object?>>>> _rows(
  AppDatabase database,
) async => {
  for (final table in database.allTables)
    table.actualTableName: [
      for (final row
          in await database
              .customSelect(
                'SELECT * FROM ${table.actualTableName} ORDER BY rowid',
              )
              .get())
        row.data,
    ],
};

Future<Map<String, int>> _sequences(AppDatabase database) async => {
  for (final row
      in await database
          .customSelect('SELECT name, seq FROM sqlite_sequence')
          .get())
    row.read<String>('name'): row.read<int>('seq'),
};

Future<List<String>> _schemas(AppDatabase database) async => [
  for (final row in await database.customSelect('PRAGMA database_list').get())
    row.read<String>('name'),
];

Future<int> _addReminder(AppDatabase database, int saleId) => database
    .into(database.reminders)
    .insert(
      RemindersCompanion.insert(
        saleId: Value(saleId),
        customerId: 1,
        changedOn: DateTime(2026, 10, 9),
        remindOn: DateTime(2027, 2, 1),
      ),
    );

const _supplierTables = [
  'suppliers',
  'supplier_invoices',
  'supplier_payments',
  'supplier_allocations',
];

Future<void> _addSupplierAccount(AppDatabase database) async {
  final at = DateTime(2026, 12, 13, 10);
  final supplier = await database
      .into(database.suppliers)
      .insert(SuppliersCompanion.insert(name: 'شركة النيل'));
  final invoice = await database
      .into(database.supplierInvoices)
      .insert(
        SupplierInvoicesCompanion.insert(
          supplierId: supplier,
          createdAt: at,
          total: 3200000,
        ),
      );
  final payment = await database
      .into(database.supplierPayments)
      .insert(
        SupplierPaymentsCompanion.insert(
          supplierId: supplier,
          amount: 1200000,
          createdAt: at,
          source: 'invoice',
        ),
      );
  await database
      .into(database.supplierAllocations)
      .insert(
        SupplierAllocationsCompanion.insert(
          paymentId: payment,
          invoiceId: invoice,
          amount: 1200000,
        ),
      );
}

void _edit(File file, List<String> statements) {
  final database = sqlite3.open(file.path);
  statements.forEach(database.execute);
  database.close();
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory temp;
  late AppDatabase db;
  late BackupLocalDataSource source;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('oil_backup_');
    db = AppDatabase(NativeDatabase(File('${temp.path}/oil.sqlite')));
    source = BackupLocalDataSource(db: db, directory: () async => temp);
  });
  tearDown(() async {
    await db.close();
    temp.deleteSync(recursive: true);
  });

  Future<File> brokenCopy(List<String> statements) async {
    await _seed(db);
    final copy = await source.snapshot();
    _edit(copy, statements);
    return copy;
  }

  File versionOneCopy([List<String> extra = const []]) {
    final file = File('${temp.path}/v1.sqlite');
    _edit(file, [
      File('test/fixtures/schema_v1.sql').readAsStringSync(),
      'PRAGMA user_version = 1',
      "INSERT INTO products (id, brand, grade, size_ml, sale_mode, cost, "
          "sealed_qty, loose_ml, min_sealed) "
          "VALUES (1, 'Castrol', '10W-40', 4000, 'both', 70000, 4, 0, 3)",
      "INSERT INTO customers (id, name) VALUES (1, 'محمد فتحي')",
      "INSERT INTO sales (id, customer_id, created_at, total, is_debt) "
          "VALUES (1, 1, 1790000000, 70000, 0)",
      "INSERT INTO sale_lines (id, sale_id, product_id, unit, qty, "
          "list_price, unit_price, cost_snapshot) "
          "VALUES (1, 1, 1, 'whole', 1, 70000, 70000, 60000)",
      "INSERT INTO settings (id, shop_name) VALUES (1, 'محل قديم')",
      ...extra,
    ]);
    return file;
  }

  File versionTwoCopy([List<String> extra = const []]) {
    final file = File('${temp.path}/v2.sqlite');
    _edit(file, [
      File('test/fixtures/schema_v2.sql').readAsStringSync(),
      'PRAGMA user_version = 2',
      ...extra,
    ]);
    return file;
  }

  Future<void> expectRefused(File copy, Matcher failure) async {
    for (var i = 0; i < 3; i++) {
      await _addSale(db, 1);
    }
    final rows = await _rows(db);
    final sequences = await _sequences(db);

    await expectLater(source.restore(copy), throwsA(failure));

    expect(await _rows(db), rows);
    expect(await _sequences(db), sequences);
    expect(await _schemas(db), ['main']);
  }

  test('a snapshot holds the rows and user_version 3, in a new file each '
      'time that replaces the one before', () async {
    await _seed(db);

    final first = await source.snapshot();
    final second = await source.snapshot();

    expect(second.path, matches(RegExp(r'/oil_snapshot_\d+\.sqlite$')));
    expect(second.parent.path, temp.path);
    expect(second.path, isNot(first.path));
    expect(first.existsSync(), isFalse);
    final copy = AppDatabase(NativeDatabase(second));
    addTearDown(copy.close);
    final version = await copy.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 3);
    expect(source.schemaVersion, 3);
    expect(await _rows(copy), await _rows(db));
  });

  test('watchChanges emits on a write, not on a snapshot', () async {
    await _seed(db);
    var changes = 0;
    final subscription = source.watchChanges().listen((_) => changes++);
    addTearDown(subscription.cancel);

    await source.snapshot();
    await pumpEventQueue();

    expect(changes, 0);

    await _addCustomer(db, 'علي');
    await pumpEventQueue();

    expect(changes, 1);
  });

  test('a brand-new database, in memory or in a new file, emits nothing on '
      'open and then emits on a write', () async {
    final memory = AppDatabase(NativeDatabase.memory());
    addTearDown(memory.close);
    for (final database in [memory, db]) {
      final local = BackupLocalDataSource(db: database);
      var changes = 0;
      final subscription = local.watchChanges().listen((_) => changes++);
      addTearDown(subscription.cancel);

      final settings = await database.select(database.settings).getSingle();
      await pumpEventQueue();

      expect(settings.shopName, 'محل الجنزوري للزيوت');
      expect(changes, 0);

      await _addCustomer(database, 'علي');
      await pumpEventQueue();

      expect(changes, 1);
    }
  });

  test('restore replaces every table, re-runs the live queries and detaches '
      'the copy', () async {
    await _seed(db);
    final copy = await source.snapshot();
    final rows = await _rows(db);
    for (var i = 0; i < 3; i++) {
      await _addSale(db, 1);
    }
    await db
        .update(db.settings)
        .write(const SettingsCompanion(shopName: Value('محل الجنزوري')));
    final sales = StreamIterator(db.select(db.sales).watch());
    final settings = StreamIterator(db.select(db.settings).watchSingle());
    addTearDown(sales.cancel);
    addTearDown(settings.cancel);
    expect(await sales.moveNext(), isTrue);
    expect(sales.current, hasLength(5));
    expect(await settings.moveNext(), isTrue);
    expect(settings.current.shopName, 'محل الجنزوري');
    var changes = 0;
    final subscription = source.watchChanges().listen((_) => changes++);
    addTearDown(subscription.cancel);

    await source.restore(copy);

    expect(await _rows(db), rows);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    expect(await _schemas(db), ['main']);
    expect(await sales.moveNext(), isTrue);
    expect(sales.current, hasLength(2));
    expect(await settings.moveNext(), isTrue);
    expect(settings.current.shopName, 'زيوت التحرير');
    await pumpEventQueue();
    expect(changes, 1);
  });

  test('a restore keeps each next id above the copy and this phone', () async {
    final customer = await _addCustomer(db, 'حسن');
    for (var i = 0; i < 5; i++) {
      await _addSale(db, customer);
    }
    final phone = AppDatabase(
      NativeDatabase(File('${temp.path}/phone.sqlite')),
    );
    await _seed(phone);
    final gone = await _addCustomer(phone, 'علي');
    await phone.customers.deleteWhere((row) => row.id.equals(gone));
    await phone.expenses.deleteAll();
    final copy = await BackupLocalDataSource(
      db: phone,
      directory: () async => temp,
    ).snapshot();
    await phone.close();

    await source.restore(copy);

    expect(await _sequences(db), {
      'products': 1,
      'customers': 2,
      'sales': 5,
      'sale_lines': 2,
      'payments': 1,
      'payment_allocations': 1,
      'expenses': 1,
      'reminders': 0,
      'suppliers': 0,
      'supplier_invoices': 0,
      'supplier_payments': 0,
      'supplier_allocations': 0,
    });
    expect(await _addSale(db, 1), 6);
  });

  test('an orphan sale line is refused before the transaction', () async {
    final copy = await brokenCopy(['DELETE FROM sales WHERE id = 2']);

    await expectRefused(copy, isA<InvalidBackupFailure>());
  });

  test('refuses a copy from a newer version', () async {
    final copy = await brokenCopy(['PRAGMA user_version = 4']);

    await expectRefused(copy, isA<IncompatibleBackupFailure>());
  });

  test('refuses a copy with no version', () async {
    final copy = await brokenCopy(['PRAGMA user_version = 0']);

    await expectRefused(copy, isA<IncompatibleBackupFailure>());
  });

  test('restores a version 1 copy and leaves reminders empty', () async {
    await _seed(db);
    await _addReminder(db, 2);
    await _addSupplierAccount(db);
    final copy = versionOneCopy();
    final sales = StreamIterator(db.select(db.sales).watch());
    addTearDown(sales.cancel);
    expect(await sales.moveNext(), isTrue);
    expect(sales.current, hasLength(2));

    await source.restore(copy);

    final rows = await _rows(db);
    expect(rows['reminders'], isEmpty);
    for (final table in _supplierTables) {
      expect(rows[table], isEmpty, reason: table);
    }
    expect(rows['sales'], hasLength(1));
    expect(rows['customers']!.single['name'], 'محمد فتحي');
    expect(rows['settings']!.single['shop_name'], 'محل قديم');
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    expect(await _schemas(db), ['main']);
    expect(await sales.moveNext(), isTrue);
    expect(sales.current, hasLength(1));
    expect(await _addReminder(db, 1), 2);
    await _addSupplierAccount(db);
  });

  test('a version 3 copy brings its reminders back', () async {
    await _seed(db);
    await _addReminder(db, 2);
    final copy = await source.snapshot();
    final rows = await _rows(db);
    await db.reminders.deleteAll();
    await _addReminder(db, 1);
    await _addReminder(db, 2);

    await source.restore(copy);

    expect(rows['reminders'], hasLength(1));
    expect(await _rows(db), rows);
  });

  test('a version 2 copy maps its reminders onto their sales', () async {
    await _seed(db);
    await _addReminder(db, 2);

    await source.restore(versionTwoCopy());

    await expectSchemaTwoReminders(db);
    final rows = await _rows(db);
    for (final table in _supplierTables) {
      expect(rows[table], isEmpty, reason: table);
    }
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    expect(await _schemas(db), ['main']);
    expect(await _addReminder(db, 4), greaterThan(5));
  });

  test('a version 3 copy brings its suppliers back', () async {
    await _seed(db);
    await _addSupplierAccount(db);
    final copy = await source.snapshot();
    final rows = await _rows(db);
    for (final table in _supplierTables.reversed) {
      await db.customStatement('DELETE FROM $table');
    }
    await _addSupplierAccount(db);

    await source.restore(copy);

    expect(await _rows(db), rows);
  });

  test('a copy whose supplier_invoices has other columns is refused', () async {
    final copy = await brokenCopy([
      'ALTER TABLE supplier_invoices ADD COLUMN note TEXT',
    ]);

    await expectRefused(copy, isA<InvalidBackupFailure>());
  });

  test(
    'a version 2 copy whose reminders have other columns is refused',
    () async {
      await _seed(db);
      final copy = versionTwoCopy([
        'ALTER TABLE reminders ADD COLUMN note TEXT',
      ]);

      await expectRefused(copy, isA<InvalidBackupFailure>());
    },
  );

  test('a version 1 copy with other columns is still refused', () async {
    await _seed(db);
    final copy = versionOneCopy(['ALTER TABLE customers DROP COLUMN phone']);

    await expectRefused(copy, isA<InvalidBackupFailure>());
  });

  test('a version 1 copy missing a table it should have is refused', () async {
    await _seed(db);
    final copy = versionOneCopy(['DROP TABLE expenses']);

    await expectRefused(copy, isA<InvalidBackupFailure>());
  });

  test('a copy breaking a CHECK is refused', () async {
    final copy = await brokenCopy([
      'PRAGMA ignore_check_constraints = ON',
      'UPDATE settings SET default_min_sealed = -1',
    ]);

    await expectRefused(copy, isA<InvalidBackupFailure>());
  });

  test('a copy missing a column is refused', () async {
    final copy = await brokenCopy(['ALTER TABLE customers DROP COLUMN phone']);

    await expectRefused(copy, isA<InvalidBackupFailure>());
  });

  test('a copy missing a table is refused', () async {
    final copy = await brokenCopy(['DROP TABLE expenses']);

    await expectRefused(copy, isA<InvalidBackupFailure>());
  });

  test('a copy without its settings row is refused', () async {
    final copy = await brokenCopy(['DELETE FROM settings']);

    await expectRefused(copy, isA<InvalidBackupFailure>());
  });

  test('a file that is not SQLite is refused before ATTACH', () async {
    await _seed(db);
    final notes = File('${temp.path}/notes.txt')
      ..writeAsStringSync('آخر نسخة: النهارده');

    await expectRefused(notes, isA<InvalidBackupFailure>());
  });

  test('scratchFile names a new file without creating it, and discard '
      'deletes a file and ignores a missing one', () async {
    final scratch = await source.scratchFile();
    final snapshot = await source.snapshot();

    expect(scratch.path, matches(RegExp(r'/oil_restore_\d+\.sqlite$')));
    expect(scratch.parent.path, temp.path);
    expect(scratch.existsSync(), isFalse);

    await source.discard(snapshot);
    await source.discard(scratch);

    expect(snapshot.existsSync(), isFalse);
  });

  for (final (name, fresh) in [
    ('snapshot', (BackupLocalDataSource source) => source.snapshot()),
    ('scratchFile', (BackupLocalDataSource source) => source.scratchFile()),
  ]) {
    test('$name deletes what a killed backup or restore left behind, and '
        'nothing else', () async {
      final left = [
        'oil_snapshot_1.sqlite',
        'oil_snapshot_1.sqlite-journal',
        'oil_restore_2.sqlite',
      ];
      for (final file in [...left, 'keep.txt']) {
        File('${temp.path}/$file').writeAsStringSync('x');
      }
      Directory('${temp.path}/whatsapp').createSync();
      await _seed(db);

      final file = await fresh(source);

      for (final file in left) {
        expect(File('${temp.path}/$file').existsSync(), isFalse);
      }
      expect(File('${temp.path}/keep.txt').existsSync(), isTrue);
      expect(File('${temp.path}/oil.sqlite').existsSync(), isTrue);
      expect(Directory('${temp.path}/whatsapp').existsSync(), isTrue);
      expect(file.parent.path, temp.path);
    });
  }
}
