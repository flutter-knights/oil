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
  Money wholePrice = const Money.pounds(950),
  Money literPrice = const Money.pounds(260),
}) {
  return Product(
    id: id,
    name: name,
    brand: brand,
    grade: grade,
    sizeMl: sizeMl,
    saleMode: saleMode,
    cost: const Money.pounds(820),
    wholePrice: saleMode == SaleMode.liter ? null : wholePrice,
    literPrice: saleMode == SaleMode.whole ? null : literPrice,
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

Product sampleUsedOil({
  int id = 9,
  String name = 'زيت مستعمل',
  int sizeMl = 20000,
  int sealedQty = 0,
  int minSealed = 0,
  DateTime? stoppedAt,
}) {
  return Product(
    id: id,
    name: name,
    brand: '',
    grade: '',
    sizeMl: sizeMl,
    saleMode: SaleMode.whole,
    cost: Money.zero,
    wholePrice: const Money.pounds(300),
    sealedQty: sealedQty,
    looseMl: 0,
    minSealed: minSealed,
    stoppedAt: stoppedAt,
    usedOil: true,
  );
}

ProductDraft usedOilDraft() {
  return const ProductDraft(
    name: 'زيت مستعمل',
    brand: '',
    grade: '',
    sizeMl: pieceSizeMl,
    saleMode: SaleMode.whole,
    cost: Money.zero,
    wholePrice: Money.pounds(300),
    sealedQty: 0,
    looseMl: 0,
    minSealed: 0,
    usedOil: true,
  );
}

Product samplePiece({
  int id = 11,
  String name = 'فلتر زيت',
  int sealedQty = 12,
  int minSealed = 3,
  DateTime? stoppedAt,
}) {
  return Product(
    id: id,
    name: name,
    brand: '',
    grade: '',
    sizeMl: pieceSizeMl,
    saleMode: SaleMode.whole,
    cost: const Money.pounds(100),
    wholePrice: const Money.pounds(150),
    sealedQty: sealedQty,
    looseMl: 0,
    minSealed: minSealed,
    stoppedAt: stoppedAt,
  );
}

ProductDraft pieceDraft({String name = 'فلتر زيت'}) {
  return ProductDraft(
    name: name,
    brand: '',
    grade: '',
    sizeMl: pieceSizeMl,
    saleMode: SaleMode.whole,
    cost: const Money.pounds(100),
    wholePrice: const Money.pounds(150),
    sealedQty: 12,
    looseMl: 0,
    minSealed: 3,
  );
}

class MockProductsRepository extends Mock implements ProductsRepository {}
