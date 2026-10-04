import 'package:flutter/material.dart';

typedef TS = TypographyStyles;

@immutable
abstract final class TypographyStyles {
  static final TextStyle bold30 = _cairo(30, FontWeight.w700, 1.367);
  static final TextStyle bold28 = _cairo(28, FontWeight.w700, 1.357);
  static final TextStyle bold24 = _cairo(24, FontWeight.w700, 1.333);
  static final TextStyle bold22 = _cairo(22, FontWeight.w700, 1.36);
  static final TextStyle bold20 = _cairo(20, FontWeight.w700, 1.50);
  static final TextStyle bold19 = _cairo(19, FontWeight.w700, 1.47);
  static final TextStyle bold18 = _cairo(18, FontWeight.w700, 1.56);
  static final TextStyle bold15 = _cairo(15, FontWeight.w700, 1.47);
  static final TextStyle bold14 = _cairo(14, FontWeight.w700, 1.50);
  static final TextStyle bold13 = _cairo(13, FontWeight.w700, 1.54);

  static final TextStyle semi15 = _cairo(15, FontWeight.w600, 1.60);
  static final TextStyle semi14 = _cairo(14, FontWeight.w600, 1.50);
  static final TextStyle semi12 = _cairo(12, FontWeight.w600, 1.50);
  static final TextStyle semi11 = _cairo(11, FontWeight.w600, 1.45);

  static final TextStyle medium14 = _cairo(14, FontWeight.w500, 1.50);
  static final TextStyle medium12 = _cairo(12, FontWeight.w500, 1.50);
  static final TextStyle medium11 = _cairo(11, FontWeight.w500, 1.45);

  static final TextStyle regular13 = _cairo(13, FontWeight.w400, 1.54);
  static final TextStyle regular12 = _cairo(12, FontWeight.w400, 1.50);
  static final TextStyle regular11 = _cairo(11, FontWeight.w400, 1.45);

  static TextStyle _cairo(double size, FontWeight weight, double height) =>
      TextStyle(
        fontFamily: 'Cairo',
        fontSize: size,
        fontWeight: weight,
        height: height,
      );
}
