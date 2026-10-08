import '../../../core/utils/money.dart';

enum LineUnit {
  whole,
  liter;

  int count(int qty) => switch (this) {
    LineUnit.whole => qty,
    LineUnit.liter => qty ~/ 1000,
  };

  Money times(Money price, int qty) => switch (this) {
    LineUnit.whole => price * qty,
    LineUnit.liter => Money(price.piasters * qty ~/ 1000),
  };
}
