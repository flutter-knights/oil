final class Money implements Comparable<Money> {
  final int piasters;

  const Money(this.piasters);

  const Money.pounds(int pounds) : piasters = pounds * 100;

  static const zero = Money(0);

  bool get isNegative => piasters < 0;

  bool get isZero => piasters == 0;

  bool get isPositive => piasters > 0;

  Money operator +(Money other) => Money(piasters + other.piasters);

  Money operator -(Money other) => Money(piasters - other.piasters);

  Money operator -() => Money(-piasters);

  Money operator *(int factor) => Money(piasters * factor);

  @override
  int compareTo(Money other) => piasters.compareTo(other.piasters);

  @override
  bool operator ==(Object other) =>
      other is Money && other.piasters == piasters;

  @override
  int get hashCode => piasters.hashCode;

  @override
  String toString() => 'Money($piasters)';
}
