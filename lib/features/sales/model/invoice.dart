import 'package:equatable/equatable.dart';

import '../../../core/utils/day_clock.dart';
import '../../../core/utils/money.dart';
import '../../products/model/oil_change.dart';
import 'line_unit.dart';
import 'reminder.dart';

class InvoiceLine extends Equatable {
  final int productId;
  final String? name;
  final String brand;
  final String grade;
  final int sizeMl;
  final LineUnit unit;
  final int qty;
  final Money unitPrice;
  final bool usedOil;

  const InvoiceLine({
    required this.productId,
    this.name,
    required this.brand,
    required this.grade,
    required this.sizeMl,
    required this.unit,
    required this.qty,
    required this.unitPrice,
    this.usedOil = false,
  });

  int get count => unit.count(qty);

  Money get total => unit.charge(unitPrice, qty);

  @override
  List<Object?> get props => [
    productId,
    name,
    brand,
    grade,
    sizeMl,
    unit,
    qty,
    unitPrice,
    usedOil,
  ];
}

class PrintedLine extends Equatable {
  final InvoiceLine line;
  final Money total;

  const PrintedLine({required this.line, required this.total});

  @override
  List<Object?> get props => [line, total];
}

List<PrintedLine> printedLines(List<InvoiceLine> lines) {
  final merged = <(int, LineUnit, Money), PrintedLine>{};
  for (final line in lines) {
    final key = (line.productId, line.unit, line.unitPrice);
    final first = merged[key];
    merged[key] = first == null
        ? PrintedLine(line: line, total: line.total)
        : PrintedLine(
            line: InvoiceLine(
              productId: first.line.productId,
              name: first.line.name,
              brand: first.line.brand,
              grade: first.line.grade,
              sizeMl: first.line.sizeMl,
              unit: first.line.unit,
              qty: first.line.qty + line.qty,
              unitPrice: first.line.unitPrice,
              usedOil: first.line.usedOil,
            ),
            total: first.total + line.total,
          );
  }
  return merged.values.toList();
}

extension InvoiceLineOil on InvoiceLine {
  OilLine get oilLine => (
    brand: brand,
    grade: grade,
    name: name,
    sizeMl: sizeMl,
    byLiter: unit == LineUnit.liter,
    qty: qty,
    usedOil: usedOil,
  );
}

typedef ReminderDates = ({DateTime remindOn, DateTime? sentAt});

class Invoice extends Equatable {
  final int id;
  final int customerId;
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
  final Map<OilKind, ReminderDates> reminders;

  const Invoice({
    required this.id,
    required this.customerId,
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
    this.reminders = const {},
  });

  bool get isOpening => lines.isEmpty;

  Money get remaining => isDebt && !isVoided ? total - paid : Money.zero;

  bool get owesOnOthers => owed.compareTo(remaining) > 0;

  Map<OilKind, OilVisit> get visits =>
      visitsOf([for (final line in lines) line.oilLine]);

  List<ReminderTarget> get reminderTargets => [
    if (!isVoided)
      for (final MapEntry(key: kind, value: visit) in visits.entries)
        ReminderTarget(
          saleId: id,
          kind: kind,
          customerId: customerId,
          changedOn: dateOnly(createdAt),
          oilGrade: visit.grade,
          remindOn: reminders[kind]?.remindOn,
          hasPhone: customerPhone?.trim().isNotEmpty ?? false,
        ),
  ];

  @override
  List<Object?> get props => [
    id,
    customerId,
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
    reminders,
  ];
}
