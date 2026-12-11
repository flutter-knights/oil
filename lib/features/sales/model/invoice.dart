import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import '../../products/model/oil_change.dart';
import 'line_unit.dart';

class InvoiceLine extends Equatable {
  final String? name;
  final String brand;
  final String grade;
  final int sizeMl;
  final LineUnit unit;
  final int qty;
  final Money unitPrice;

  const InvoiceLine({
    this.name,
    required this.brand,
    required this.grade,
    required this.sizeMl,
    required this.unit,
    required this.qty,
    required this.unitPrice,
  });

  int get count => unit.count(qty);

  Money get total => unit.charge(unitPrice, qty);

  @override
  List<Object?> get props => [name, brand, grade, sizeMl, unit, qty, unitPrice];
}

class Invoice extends Equatable {
  final int id;
  final DateTime createdAt;
  final String customerName;
  final String? customerPhone;
  final String? plate;
  final bool isDebt;
  final Money total;
  final Money paid;
  final List<InvoiceLine> lines;
  final bool isVoided;
  final Money owed;

  const Invoice({
    required this.id,
    required this.createdAt,
    required this.customerName,
    this.customerPhone,
    this.plate,
    required this.isDebt,
    required this.total,
    required this.paid,
    required this.lines,
    this.isVoided = false,
    required this.owed,
  });

  bool get isOpening => lines.isEmpty;

  Money get remaining => isDebt && !isVoided ? total - paid : Money.zero;

  bool get owesOnOthers => owed.compareTo(remaining) > 0;

  DateTime? nextOilChange(DateTime today) {
    if (isVoided) return null;
    final visit = visitOf([
      for (final line in lines)
        (
          brand: line.brand,
          grade: line.grade,
          name: line.name,
          sizeMl: line.sizeMl,
          byLiter: line.unit == LineUnit.liter,
          qty: line.qty,
        ),
    ]);
    if (visit == null) return null;
    final due = addMonths(createdAt, intervalMonths(visit.grade));
    return switch (statusOn(due, today)) {
      OilStatus.late || OilStatus.stale => null,
      _ => due,
    };
  }

  @override
  List<Object?> get props => [
    id,
    createdAt,
    customerName,
    customerPhone,
    plate,
    isDebt,
    total,
    paid,
    lines,
    isVoided,
    owed,
  ];
}
