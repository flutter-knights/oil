import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('foreign keys are enforced', () async {
    final row = await db.customSelect('PRAGMA foreign_keys').getSingle();

    expect(row.read<int>('foreign_keys'), 1);
  });

  test('a sale mode outside whole, liter and both is rejected', () async {
    await expectLater(
      db
          .into(db.products)
          .insert(
            ProductsCompanion.insert(
              brand: 'Mobil',
              grade: '5W-30',
              sizeMl: 4000,
              saleMode: 'crate',
              cost: 82000,
              sealedQty: 10,
              looseMl: 0,
              minSealed: 3,
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });
}
