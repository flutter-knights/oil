import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/typography_styles.dart';

void main() {
  test('bold styles match the design', () {
    expect(TS.bold22.fontSize, 22);
    expect(TS.bold22.fontWeight, FontWeight.w700);
    expect(TS.bold22.height, 1.36);
    expect(TS.bold20.fontSize, 20);
    expect(TS.bold19.fontSize, 19);
    expect(TS.bold18.fontSize, 18);
    expect(TS.bold15.fontSize, 15);
    expect(TS.bold13.fontSize, 13);
  });

  test('semibold, medium and regular styles match the design', () {
    expect(TS.semi14.fontSize, 14);
    expect(TS.semi14.fontWeight, FontWeight.w600);
    expect(TS.semi12.fontWeight, FontWeight.w600);
    expect(TS.semi11.fontWeight, FontWeight.w600);
    expect(TS.medium14.fontWeight, FontWeight.w500);
    expect(TS.medium12.fontWeight, FontWeight.w500);
    expect(TS.medium11.fontWeight, FontWeight.w500);
    expect(TS.regular12.fontWeight, FontWeight.w400);
    expect(TS.regular11.fontSize, 11);
    expect(TS.regular11.fontWeight, FontWeight.w400);
  });

  test('kit styles match the design', () {
    expect(TS.bold30.fontSize, 30);
    expect(TS.bold30.height, 1.367);
    expect(TS.bold28.fontSize, 28);
    expect(TS.bold28.height, 1.357);
    expect(TS.bold24.fontSize, 24);
    expect(TS.bold24.height, 1.333);
    expect(TS.bold14.fontSize, 14);
    expect(TS.bold14.fontWeight, FontWeight.w700);
    expect(TS.regular13.fontSize, 13);
    expect(TS.regular13.fontWeight, FontWeight.w400);
    expect(TS.regular13.height, 1.54);
  });

  test('every style is Cairo', () {
    for (final style in [
      TS.bold30,
      TS.bold28,
      TS.bold24,
      TS.bold22,
      TS.bold20,
      TS.bold19,
      TS.bold18,
      TS.bold15,
      TS.bold14,
      TS.bold13,
      TS.semi14,
      TS.semi12,
      TS.semi11,
      TS.medium14,
      TS.medium12,
      TS.medium11,
      TS.regular13,
      TS.regular12,
      TS.regular11,
    ]) {
      expect(style.fontFamily, 'Cairo');
    }
  });

  test('no style carries a colour', () {
    for (final style in [TS.bold22, TS.semi14, TS.medium12, TS.regular11]) {
      expect(style.color, isNull);
    }
  });
}
