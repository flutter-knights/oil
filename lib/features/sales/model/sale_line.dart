import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import '../../products/model/oil_change.dart';
import '../../products/model/product.dart';
import 'line_unit.dart';

class SaleLine extends Equatable {
  final Product product;
  final LineUnit unit;
  final int qty;
  final Money listPrice;
  final Money unitPrice;

  const SaleLine({
    required this.product,
    required this.unit,
    required this.qty,
    required this.listPrice,
    required this.unitPrice,
  });

  int get count => unit.count(qty);

  Money get total => unit.charge(unitPrice, qty);

  Money get listTotal => unit.charge(listPrice, qty);

  Money get discount => listPrice - unitPrice;

  bool get belowCost =>
      unitPrice.compareTo(unitCost) < 0 && unitPrice.compareTo(listPrice) < 0;

  Money get unitCost => switch (unit) {
    LineUnit.whole => product.cost,
    LineUnit.liter => Money(
      (product.cost.piasters * 1000 / product.sizeMl).round(),
    ),
  };

  @override
  List<Object?> get props => [product, unit, qty, listPrice, unitPrice];
}

extension SaleLineOil on SaleLine {
  OilLine get oilLine => (
    brand: product.brand,
    grade: product.grade,
    name: product.name,
    sizeMl: product.sizeMl,
    byLiter: unit == LineUnit.liter,
    qty: qty,
    usedOil: product.usedOil,
  );
}
