import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/color_scheme.dart';
import 'package:oil/app/theme/light_theme.dart';

void main() {
  test('carries the design colour scheme', () {
    expect(lightTheme.colorScheme.primary, AppColors.blue600);
    expect(lightTheme.colorScheme.brightness, Brightness.light);
    expect(lightTheme.useMaterial3, isTrue);
  });

  test('page background is the grey surface, cards are white', () {
    expect(lightTheme.scaffoldBackgroundColor, AppColors.grey050);
    expect(lightTheme.cardTheme.color, AppColors.white);
    expect(lightTheme.scaffoldBackgroundColor, isNot(lightTheme.cardTheme.color));
  });

  test('dividers and app bar use the design tokens', () {
    expect(lightTheme.dividerTheme.color, AppColors.grey200);
    expect(lightTheme.appBarTheme.backgroundColor, AppColors.white);
    expect(lightTheme.appBarTheme.elevation, 0);
  });

  test('sets no textTheme font family, matching wakil', () {
    final untouched =
        ThemeData(useMaterial3: true, colorScheme: lightColorScheme).textTheme;

    expect(lightTheme.textTheme, untouched);
    expect(lightTheme.textTheme.bodyLarge?.fontFamily, isNot('Cairo'));
  });
}
