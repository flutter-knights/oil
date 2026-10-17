import 'package:mocktail/mocktail.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/model/product_draft.dart';
import 'package:oil/features/products/model/sale_mode.dart';

Product sampleProduct({
  int id = 1,
  String? name,
  String brand = 'Mobil',
  String grade = '5W-30',
  int sizeMl = 4000,
  SaleMode saleMode = SaleMode.both,
  int sealedQty = 12,
  int looseMl = 2500,
  int minSealed = 3,
  DateTime? stoppedAt,
  String? barcode,
}) {
  return Product(
    id: id,
    name: name,
    brand: brand,
    grade: grade,
    sizeMl: sizeMl,
    saleMode: saleMode,
    cost: const Money.pounds(820),
    wholePrice: saleMode == SaleMode.liter ? null : const Money.pounds(950),
    literPrice: saleMode == SaleMode.whole ? null : const Money.pounds(260),
    sealedQty: sealedQty,
    looseMl: looseMl,
    minSealed: minSealed,
    stoppedAt: stoppedAt,
    barcode: barcode,
  );
}

ProductDraft sampleDraft({
  String? name,
  String brand = 'Mobil',
  String grade = '5W-30',
  int sizeMl = 4000,
  SaleMode saleMode = SaleMode.both,
  int sealedQty = 12,
  int looseMl = 2500,
  String? barcode,
}) {
  return ProductDraft(
    name: name,
    brand: brand,
    grade: grade,
    sizeMl: sizeMl,
    saleMode: saleMode,
    cost: const Money.pounds(820),
    wholePrice: saleMode == SaleMode.liter ? null : const Money.pounds(950),
    literPrice: saleMode == SaleMode.whole ? null : const Money.pounds(260),
    sealedQty: sealedQty,
    looseMl: looseMl,
    minSealed: 3,
    barcode: barcode,
  );
}

class MockProductsRepository extends Mock implements ProductsRepository {}
