import 'package:mocktail/mocktail.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/debts/model/allocation.dart';
import 'package:oil/features/debts/model/debt_invoice.dart';
import 'package:oil/features/debts/model/payment.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/sales/model/customer.dart';

import 'sales.dart';

final sampleToday = DateTime(2026, 9, 25);

class MockDebtsRepository extends Mock implements DebtsRepository {}

DebtInvoice sampleDebtInvoice({
  int id = 1042,
  DateTime? createdAt,
  String plate = 'س ب ع 2190',
  bool isOpening = false,
  Money total = const Money.pounds(500),
  Money paid = const Money.pounds(200),
  LatestAllocation? latest,
}) => DebtInvoice(
  id: id,
  createdAt: createdAt ?? DateTime(2026, 9, 12, 10),
  plate: plate,
  isOpening: isOpening,
  total: total,
  paid: paid,
  latest: latest,
);

Payment samplePayment({
  int id = 7,
  DateTime? createdAt,
  Money amount = const Money.pounds(200),
  List<Allocation>? allocations,
  bool isCollection = true,
  bool isVoided = false,
}) => Payment(
  id: id,
  createdAt: createdAt ?? DateTime(2026, 9, 15, 11),
  amount: amount,
  allocations:
      allocations ??
      const [Allocation(saleId: 1042, amount: Money.pounds(200))],
  isCollection: isCollection,
  isVoided: isVoided,
);

Statement sampleStatement({
  Customer? customer,
  List<DebtInvoice>? open,
  List<DebtInvoice> paidOff = const [],
  List<Payment>? payments,
}) => Statement(
  customer:
      customer ??
      sampleCustomer(id: 12, name: 'أحمد سعيد', phone: '01012345678'),
  open:
      open ??
      [
        sampleDebtInvoice(
          latest: (
            amount: const Money.pounds(200),
            paidAt: DateTime(2026, 9, 15, 11),
          ),
        ),
        sampleDebtInvoice(
          id: 1057,
          createdAt: DateTime(2026, 9, 20, 10),
          plate: 'ط م ر 441',
          total: const Money.pounds(1000),
          paid: Money.zero,
        ),
      ],
  paidOff: paidOff,
  payments: payments ?? [samplePayment()],
);

Statement sampleDebtor({
  required int id,
  String name = 'محمد فتحي',
  required int pounds,
}) => sampleStatement(
  customer: sampleCustomer(id: id, name: name),
  open: [
    sampleDebtInvoice(
      id: 1000 + id,
      total: Money.pounds(pounds),
      paid: Money.zero,
    ),
  ],
  payments: const [],
);
