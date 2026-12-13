import 'money.dart';

typedef Owed = ({int id, Money remaining});
typedef Share = ({int id, Money amount});

List<Share> allocateOldestFirst(Money amount, List<Owed> open) {
  final owed = open.fold(Money.zero, (sum, entry) => sum + entry.remaining);
  if (amount.piasters <= 0 || amount.compareTo(owed) > 0) {
    throw ArgumentError.value(amount, 'amount');
  }
  final shares = <Share>[];
  var left = amount;
  for (final entry in open) {
    if (left.isZero) break;
    final share = left.compareTo(entry.remaining) < 0 ? left : entry.remaining;
    shares.add((id: entry.id, amount: share));
    left -= share;
  }
  return shares;
}
