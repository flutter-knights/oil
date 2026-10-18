import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import 'sale_mode.dart';

class ProductDraft extends Equatable {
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
  final bool usedOil;
  final String? barcode;

  const ProductDraft({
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
    this.usedOil = false,
    this.barcode,
  });

  @override
  List<Object?> get props => [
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
    usedOil,
    barcode,
  ];
}
