import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import '../../../core/utils/search_text.dart';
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

  bool get named => usedOil || byPiece;

  bool get isNegative => sealedQty < 0 || looseMl < 0;

  bool get isRunningLow =>
      !usedOil &&
      !isStopped &&
      (isNegative || (minSealed > 0 && sealedQty <= minSealed));

  StockLevel get stock => (sealedQty: sealedQty, looseMl: looseMl);

  String get foldedIdentity => identityKey(brand, grade, sizeMl);

  ({bool whole, bool liter}) costAboveWith({
    Money? cost,
    Money? wholePrice,
    Money? literPrice,
  }) {
    final next = cost ?? this.cost;
    Money? checked(Money? price, Money? stored) =>
        next == this.cost && (price == null || price == stored)
        ? null
        : price ?? stored;
    return costAbove(
      next,
      sizeMl: sizeMl,
      wholePrice: checked(wholePrice, this.wholePrice),
      literPrice: checked(literPrice, this.literPrice),
    );
  }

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

String identityKey(String brand, String grade, int sizeMl) =>
    '${SearchText.fold(brand)}|${SearchText.fold(grade)}|$sizeMl';

Set<String> takenNames(Iterable<Product> products, {int? except}) => {
  for (final product in products)
    if (product.named && product.id != except)
      SearchText.fold(product.name ?? ''),
};

bool nameTaken(Set<String> taken, String? name, {String? kept}) =>
    name != null &&
    SearchText.fold(name) != SearchText.fold(kept ?? '') &&
    taken.contains(SearchText.fold(name));

Set<String> activeOilIdentities(Iterable<Product> products) => {
  for (final product in products)
    if (!product.isStopped && !product.usedOil && !product.byPiece)
      product.foldedIdentity,
};

({bool whole, bool liter}) costAbove(
  Money cost, {
  int? sizeMl,
  Money? wholePrice,
  Money? literPrice,
}) => (
  whole: wholePrice != null && cost.piasters > wholePrice.piasters,
  liter:
      literPrice != null &&
      sizeMl != null &&
      cost.piasters * 1000.0 > literPrice.piasters * sizeMl.toDouble(),
);

List<Product> runningLow(List<Product> products) => [
  for (final product in products)
    if (product.isRunningLow && product.isNegative) product,
  for (final product in products)
    if (product.isRunningLow && !product.isNegative) product,
];
