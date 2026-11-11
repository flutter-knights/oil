import '../../../core/utils/money.dart';

enum LineUnit {
  whole,
  liter;

  int get minCount => switch (this) {
    LineUnit.whole => 1,
    LineUnit.liter => -2,
  };

  int count(int qty) => switch (this) {
    LineUnit.whole => qty,
    LineUnit.liter => qty >= 1000 ? qty ~/ 1000 : 1 + (qty - 1000) ~/ 250,
  };

  int qty(int count) => switch (this) {
    LineUnit.whole => count,
    LineUnit.liter => count >= 1 ? count * 1000 : 1000 + (count - 1) * 250,
  };

  Money times(Money price, int qty) => switch (this) {
    LineUnit.whole => price * qty,
    LineUnit.liter => Money(price.piasters * qty ~/ 1000),
  };

  Money charge(Money price, int qty) => switch (this) {
    LineUnit.whole => times(price, qty),
    LineUnit.liter => Money.pounds((times(price, qty).piasters + 50) ~/ 100),
  };
}
