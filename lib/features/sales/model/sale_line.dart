import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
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

  int get count => switch (unit) {
    LineUnit.whole => qty,
    LineUnit.liter => qty ~/ 1000,
  };

  Money get total => _times(unitPrice);

  Money get listTotal => _times(listPrice);

  Money get discount => listPrice - unitPrice;

  Money get unitCost => switch (unit) {
    LineUnit.whole => product.cost,
    LineUnit.liter => Money(
      (product.cost.piasters * 1000 / product.sizeMl).round(),
    ),
  };

  Money _times(Money price) => switch (unit) {
    LineUnit.whole => price * qty,
    LineUnit.liter => Money(price.piasters * qty ~/ 1000),
  };

  @override
  List<Object?> get props => [product, unit, qty, listPrice, unitPrice];
}
