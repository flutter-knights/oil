import 'package:equatable/equatable.dart';

import '../../../core/utils/allocation.dart';
import '../../../core/utils/money.dart';
import 'supplier.dart';
import 'supplier_invoice.dart';
import 'supplier_payment.dart';

class InvoiceVoid extends Equatable {
  final Money paidNow;
  final List<SupplierPayment> payments;
  final List<SupplierShare> reopened;
  final Money after;

  const InvoiceVoid({
    required this.paidNow,
    required this.payments,
    required this.reopened,
    required this.after,
  });

  @override
  List<Object?> get props => [paidNow, payments, reopened, after];
}

class SupplierAccount extends Equatable {
  final Supplier supplier;
  final List<SupplierInvoice> open;
  final List<SupplierInvoice> paidOff;
  final List<SupplierPayment> payments;

  const SupplierAccount({
    required this.supplier,
    required this.open,
    required this.paidOff,
    required this.payments,
  });

  static const empty = SupplierAccount(
    supplier: Supplier(id: 0, name: ''),
    open: [],
    paidOff: [],
    payments: [],
  );

  Money get remaining =>
      open.fold(Money.zero, (sum, invoice) => sum + invoice.remaining);

  List<SupplierShare> split(Money amount) {
    final byId = {for (final invoice in open) invoice.id: invoice};
    final shares = allocateOldestFirst(amount, [
      for (final invoice in open)
        (id: invoice.id, remaining: invoice.remaining),
    ]);
    return [
      for (final share in shares)
        SupplierShare(
          invoiceId: share.id,
          invoiceAt: byId[share.id]!.createdAt,
          isOpening: byId[share.id]!.isOpening,
          amount: share.amount,
        ),
    ];
  }

  List<({SupplierShare share, Money owed, bool reopens})> reopenedBy(
    SupplierPayment payment,
  ) {
    final remainingById = {
      for (final invoice in open) invoice.id: invoice.remaining,
    };
    return payment.shares.map((share) {
      final left = remainingById[share.invoiceId];
      return (
        share: share,
        owed: (left ?? Money.zero) + share.amount,
        reopens: left == null,
      );
    }).toList();
  }

  Money remainingWithout(SupplierPayment payment) =>
      payment.shares.fold(remaining, (sum, share) => sum + share.amount);

  InvoiceVoid voidOf(SupplierInvoice invoice) {
    final live = [
      for (final payment in payments)
        if (!payment.isVoided &&
            payment.shares.any((share) => share.invoiceId == invoice.id))
          payment,
    ];
    final others = [
      for (final payment in live)
        if (!payment.withInvoice) payment,
    ];
    final reopened = <int, SupplierShare>{};
    for (final payment in others) {
      for (final share in payment.shares) {
        if (share.invoiceId == invoice.id) continue;
        final held = reopened[share.invoiceId];
        reopened[share.invoiceId] = held == null
            ? share
            : SupplierShare(
                invoiceId: share.invoiceId,
                invoiceAt: held.invoiceAt,
                isOpening: held.isOpening,
                amount: held.amount + share.amount,
              );
      }
    }
    final shares = reopened.values.toList()
      ..sort((a, b) {
        final byDay = a.invoiceAt.compareTo(b.invoiceAt);
        return byDay != 0 ? byDay : a.invoiceId.compareTo(b.invoiceId);
      });
    return InvoiceVoid(
      paidNow: live
          .where((payment) => payment.withInvoice)
          .fold(Money.zero, (sum, payment) => sum + payment.amount),
      payments: others,
      reopened: shares,
      after: shares.fold(
        remaining - invoice.remaining,
        (sum, share) => sum + share.amount,
      ),
    );
  }

  @override
  List<Object?> get props => [supplier, open, paidOff, payments];
}
