import 'package:equatable/equatable.dart';

import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../../products/model/product.dart';
import '../../products/model/sale_mode.dart';
import '../model/line_unit.dart';
import '../model/sale_line.dart';
import '../model/stock.dart';

enum SaleLineField { product, price }

final class SaleLineState extends Equatable {
  final List<Product> products;
  final List<SaleLine> earlierLines;
  final Product? product;
  final LineUnit unit;
  final int count;
  final String price;
  final Map<SaleLineField, FieldError> errors;
  final SaleLine? result;

  const SaleLineState({
    this.products = const [],
    this.earlierLines = const [],
    this.product,
    this.unit = LineUnit.whole,
    this.count = 1,
    this.price = '',
    this.errors = const {},
    this.result,
  });

  List<LineUnit> get units => switch (product?.saleMode) {
    null => const [],
    SaleMode.whole => const [LineUnit.whole],
    SaleMode.liter => const [LineUnit.liter],
    SaleMode.both => const [LineUnit.whole, LineUnit.liter],
  };

  Money? get listPrice => switch (unit) {
    LineUnit.whole => product?.wholePrice,
    LineUnit.liter => product?.literPrice,
  };

  Money? get unitPrice {
    final pounds = DigitsInputFormatter.wholeNumber(price);
    return pounds == null || pounds <= 0 ? null : Money.pounds(pounds);
  }

  SaleLine? get line {
    final picked = product;
    final list = listPrice;
    final agreed = unitPrice;
    if (picked == null || list == null || agreed == null) return null;
    return SaleLine(
      product: picked,
      unit: unit,
      qty: unit == LineUnit.liter ? count * 1000 : count,
      listPrice: list,
      unitPrice: agreed,
    );
  }

  StockLevel? get available {
    final picked = product;
    if (picked == null) return null;
    var stock = picked.stock;
    for (final earlier in earlierLines) {
      if (earlier.product.id != picked.id) continue;
      stock = stockAfter(
        stock,
        sizeMl: picked.sizeMl,
        unit: earlier.unit,
        qty: earlier.qty,
      );
    }
    return stock;
  }

  SaleLineState copyWith({
    Product? Function()? product,
    LineUnit? unit,
    int? count,
    String? price,
    Map<SaleLineField, FieldError>? errors,
    SaleLine? Function()? result,
  }) {
    return SaleLineState(
      products: products,
      earlierLines: earlierLines,
      product: product == null ? this.product : product(),
      unit: unit ?? this.unit,
      count: count ?? this.count,
      price: price ?? this.price,
      errors: errors ?? this.errors,
      result: result == null ? this.result : result(),
    );
  }

  @override
  List<Object?> get props => [
    products,
    earlierLines,
    product,
    unit,
    count,
    price,
    errors,
    result,
  ];
}
