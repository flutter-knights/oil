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

  DateTime? get lastPaymentAt => payments.firstOrNull?.createdAt;

  @override
  List<Object?> get props => [customer, open, paidOff, payments];
}
