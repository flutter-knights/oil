import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import '../../sales/model/customer.dart';
import 'debt_invoice.dart';
import 'payment.dart';

class Statement extends Equatable {
  final Customer customer;
  final List<DebtInvoice> open;
  final List<DebtInvoice> paidOff;
  final List<Payment> payments;

  const Statement({
    required this.customer,
    required this.open,
    required this.paidOff,
    required this.payments,
  });

  Money get remaining =>
      open.fold(Money.zero, (sum, invoice) => sum + invoice.remaining);

  List<String> get openPlates => {
    for (final invoice in open)
      if (invoice.plate.isNotEmpty) invoice.plate,
  }.toList();

  List<DebtInvoice> openOn(String plate) => [
    for (final invoice in open)
      if (invoice.plate == plate) invoice,
  ];

  Money remainingOn(String plate) =>
      openOn(plate).fold(Money.zero, (sum, invoice) => sum + invoice.remaining);

  List<DebtInvoice> get allInvoices => [...open, ...paidOff]
    ..sort((a, b) {
      final byDate = a.createdAt.compareTo(b.createdAt);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });

  List<Payment> get paymentsOldestFirst => [
    for (final payment in payments.reversed)
      if (!payment.isVoided) payment,
  ];

  DateTime? get lastPaymentAt =>
      payments.where((payment) => !payment.isVoided).firstOrNull?.createdAt;

  List<({int saleId, Money owed, bool reopens})> reopenedBy(Payment payment) {
    final remainingById = {
      for (final invoice in open) invoice.id: invoice.remaining,
    };
    return payment.allocations.map((allocation) {
      final left = remainingById[allocation.saleId];
      return (
        saleId: allocation.saleId,
        owed: (left ?? Money.zero) + allocation.amount,
        reopens: left == null,
      );
    }).toList();
  }

  Money remainingWithout(Payment payment) => payment.allocations.fold(
    remaining,
    (sum, allocation) => sum + allocation.amount,
  );

  @override
  List<Object?> get props => [customer, open, paidOff, payments];
}
