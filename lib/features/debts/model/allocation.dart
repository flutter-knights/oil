import 'package:equatable/equatable.dart';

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
  final owed = open.fold(Money.zero, (sum, invoice) => sum + invoice.remaining);
  if (amount.piasters <= 0 || amount.compareTo(owed) > 0) {
    throw ArgumentError.value(amount, 'amount');
  }
  final allocations = <Allocation>[];
  var left = amount;
  for (final invoice in open) {
    if (left.isZero) break;
    final share = left.compareTo(invoice.remaining) < 0
        ? left
        : invoice.remaining;
    allocations.add(Allocation(saleId: invoice.id, amount: share));
    left -= share;
  }
  return allocations;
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
