import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/money.dart';
import '../model/product.dart';
import '../model/product_draft.dart';
import '../model/sale_mode.dart';

class ProductsLocalDataSource {
  final AppDatabase db;

  const ProductsLocalDataSource({required this.db});

  Stream<List<Product>> watchAll() => _ordered().watch().map(_toProducts);

  Future<List<Product>> getAll() => _ordered().get().then(_toProducts);

  Future<int> add(ProductDraft draft) {
    return db
        .into(db.products)
        .insert(
          ProductsCompanion.insert(
            name: Value(draft.name),
            brand: draft.brand,
            grade: draft.grade,
            sizeMl: draft.sizeMl,
            saleMode: draft.saleMode.name,
            cost: draft.cost.piasters,
            wholePrice: Value(draft.wholePrice?.piasters),
            literPrice: Value(draft.literPrice?.piasters),
            sealedQty: draft.sealedQty,
            looseMl: draft.looseMl,
            minSealed: draft.minSealed,
            usedOil: Value(draft.usedOil),
            barcode: Value(draft.barcode),
          ),
        );
  }

  Future<Product?> getById(int id) async {
    final row = await (db.select(
      db.products,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toProduct(row);
  }

  Future<void> restock(
    int id, {
    required int addedSealed,
    required int addedLooseMl,
    required Money cost,
  }) {
    return db.transaction(() async {
      final row = await (db.select(
        db.products,
      )..where((row) => row.id.equals(id))).getSingle();
      await (db.update(db.products)..where((row) => row.id.equals(id))).write(
        ProductsCompanion(
          sealedQty: Value(row.sealedQty + addedSealed),
          looseMl: Value(row.looseMl + addedLooseMl),
          cost: Value(cost.piasters),
        ),
      );
    });
  }

  Future<void> update(int id, ProductDraft draft) {
    return (db.update(db.products)..where((row) => row.id.equals(id))).write(
      ProductsCompanion(
        name: Value(draft.name),
        brand: Value(draft.brand),
        grade: Value(draft.grade),
        sizeMl: Value(draft.sizeMl),
        saleMode: Value(draft.saleMode.name),
        wholePrice: Value(draft.wholePrice?.piasters),
        literPrice: Value(draft.literPrice?.piasters),
        minSealed: Value(draft.minSealed),
        barcode: Value(draft.barcode),
      ),
    );
  }

  Future<void> setStock(int id, StockLevel stock) {
    return (db.update(db.products)..where((row) => row.id.equals(id))).write(
      ProductsCompanion(
        sealedQty: Value(stock.sealedQty),
        looseMl: Value(stock.looseMl),
      ),
    );
  }

  Future<void> stop(int id) => _setStoppedAt(id, DateTime.now());

  Future<void> reactivate(int id) => _setStoppedAt(id, null);

  Future<void> _setStoppedAt(int id, DateTime? stoppedAt) {
    return (db.update(db.products)..where((row) => row.id.equals(id))).write(
      ProductsCompanion(stoppedAt: Value(stoppedAt)),
    );
  }

  SimpleSelectStatement<$ProductsTable, ProductRow> _ordered() {
    return db.select(db.products)..orderBy([
      (row) => OrderingTerm.asc(row.brand),
      (row) => OrderingTerm.asc(row.grade),
      (row) => OrderingTerm.asc(row.sizeMl),
      (row) => OrderingTerm.asc(row.name),
    ]);
  }

  List<Product> _toProducts(List<ProductRow> rows) => [
    for (final row in rows) _toProduct(row),
  ];

  Product _toProduct(ProductRow row) {
    final wholePrice = row.wholePrice;
    final literPrice = row.literPrice;
    return Product(
      id: row.id,
      name: row.name,
      brand: row.brand,
      grade: row.grade,
      sizeMl: row.sizeMl,
      saleMode: SaleMode.values.byName(row.saleMode),
      cost: Money(row.cost),
      wholePrice: wholePrice == null ? null : Money(wholePrice),
      literPrice: literPrice == null ? null : Money(literPrice),
      sealedQty: row.sealedQty,
      looseMl: row.looseMl,
      minSealed: row.minSealed,
      stoppedAt: row.stoppedAt,
      usedOil: row.usedOil,
      barcode: row.barcode,
    );
  }
}
