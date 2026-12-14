import 'package:equatable/equatable.dart';

import '../../../core/utils/allocation.dart';
import '../../../core/utils/money.dart';
import 'debt_invoice.dart';

class Allocation extends Equatable {
  final int saleId;
  final Money amount;

  const Allocation({required this.saleId, required this.amount});

  @override
  List<Object?> get props => [saleId, amount];
}

List<Allocation> allocate(Money amount, List<DebtInvoice> open) {
  final shares = allocateOldestFirst(amount, [
    for (final invoice in open) (id: invoice.id, remaining: invoice.remaining),
  ]);
  return [
    for (final share in shares)
      Allocation(saleId: share.id, amount: share.amount),
  ];
}

List<Allocation>? allocateTo(Money amount, int saleId, List<DebtInvoice> open) {
  for (final invoice in open) {
    if (invoice.id != saleId) continue;
    if (amount.piasters <= 0 || amount.compareTo(invoice.remaining) > 0) {
      return null;
    }
    return [Allocation(saleId: saleId, amount: amount)];
  }
  return null;
}
