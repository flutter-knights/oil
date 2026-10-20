import 'dart:math';

import 'package:equatable/equatable.dart';

import '../../products/model/product.dart';
import 'line_unit.dart';
import 'sale_line.dart';

StockLevel stockAfter(
  StockLevel stock, {
  required int sizeMl,
  required LineUnit unit,
  required int qty,
}) {
  final (:sealedQty, :looseMl) = stock;
  switch (unit) {
    case LineUnit.whole:
      return (sealedQty: sealedQty - qty, looseMl: looseMl);
    case LineUnit.liter:
      final missing = qty - looseMl;
      final opened = missing > 0 && sealedQty > 0
          ? min((missing / sizeMl).ceil(), sealedQty)
          : 0;
      return (
        sealedQty: sealedQty - opened,
        looseMl: looseMl + opened * sizeMl - qty,
      );
  }
}

StockLevel stockRestored(
  StockLevel stock, {
  required LineUnit unit,
  required int qty,
}) {
  final (:sealedQty, :looseMl) = stock;
  return switch (unit) {
    LineUnit.whole => (sealedQty: sealedQty + qty, looseMl: looseMl),
    LineUnit.liter => (sealedQty: sealedQty, looseMl: looseMl + qty),
  };
}

class Shortage extends Equatable {
  final SaleLine line;
  final int requested;
  final int available;
  final int after;

  const Shortage({
    required this.line,
    required this.requested,
    required this.available,
    required this.after,
  });

  @override
  List<Object?> get props => [line, requested, available, after];
}

Shortage? shortageFor(SaleLine line, Iterable<SaleLine> earlierLines) {
  final product = line.product;
  if (product.usedOil) return null;
  var stock = product.stock;
  for (final next in [
    ...earlierLines.where((earlier) => earlier.product.id == product.id),
    line,
  ]) {
    stock = stockAfter(
      stock,
      sizeMl: product.sizeMl,
      unit: next.unit,
      qty: next.qty,
    );
  }
  final after = switch (line.unit) {
    LineUnit.whole => stock.sealedQty,
    LineUnit.liter => stock.looseMl,
  };
  if (after >= 0) return null;
  return Shortage(
    line: line,
    requested: line.qty,
    available: line.qty + after,
    after: after,
  );
}
