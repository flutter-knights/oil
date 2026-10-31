import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import 'sale_mode.dart';

typedef StockLevel = ({int sealedQty, int looseMl});

const pieceSizeMl = 0;

class Product extends Equatable {
  final int id;
  final String? name;
  final String brand;
  final String grade;
  final int sizeMl;
  final SaleMode saleMode;
  final Money cost;
  final Money? wholePrice;
  final Money? literPrice;
  final int sealedQty;
  final int looseMl;
  final int minSealed;
  final DateTime? stoppedAt;
  final bool usedOil;
  final String? barcode;

  const Product({
    required this.id,
    this.name,
    required this.brand,
    required this.grade,
    required this.sizeMl,
    required this.saleMode,
    required this.cost,
    this.wholePrice,
    this.literPrice,
    required this.sealedQty,
    required this.looseMl,
    required this.minSealed,
    this.stoppedAt,
    this.usedOil = false,
    this.barcode,
  });

  bool get isStopped => stoppedAt != null;

  bool get byPiece => sizeMl == pieceSizeMl;

  bool get isNegative => sealedQty < 0 || looseMl < 0;

  bool get isRunningLow =>
      !usedOil &&
      !isStopped &&
      (isNegative || (minSealed > 0 && sealedQty <= minSealed));

  StockLevel get stock => (sealedQty: sealedQty, looseMl: looseMl);

  @override
  List<Object?> get props => [
    id,
    name,
    brand,
    grade,
    sizeMl,
    saleMode,
    cost,
    wholePrice,
    literPrice,
    sealedQty,
    looseMl,
    minSealed,
    stoppedAt,
    usedOil,
    barcode,
  ];
}

({bool whole, bool liter}) costAbove(
  Money cost, {
  required int sizeMl,
  Money? wholePrice,
  Money? literPrice,
}) => (
  whole: wholePrice != null && cost.piasters > wholePrice.piasters,
  liter:
      literPrice != null && cost.piasters * 1000 > literPrice.piasters * sizeMl,
);

List<Product> runningLow(List<Product> products) => [
  for (final product in products)
    if (product.isRunningLow && product.isNegative) product,
  for (final product in products)
    if (product.isRunningLow && !product.isNegative) product,
];
