import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/color_scheme.dart';
import 'package:oil/app/theme/light_theme.dart';

import '../../support/contrast.dart';

void main() {
  test('carries the design colour scheme', () {
    expect(lightTheme.colorScheme.primary, AppColors.blue600);
    expect(lightTheme.colorScheme.brightness, Brightness.light);
    expect(lightTheme.useMaterial3, isTrue);
  });

  test('page background is the grey surface, cards are white', () {
    expect(lightTheme.scaffoldBackgroundColor, AppColors.grey050);
    expect(lightTheme.cardTheme.color, AppColors.white);
    expect(
      lightTheme.scaffoldBackgroundColor,
      isNot(lightTheme.cardTheme.color),
    );
  });

  test('dividers and app bar use the design tokens', () {
    expect(lightTheme.dividerTheme.color, AppColors.grey200);
    expect(lightTheme.appBarTheme.backgroundColor, AppColors.white);
    expect(lightTheme.appBarTheme.elevation, 0);
  });

  test('sets no textTheme font family, matching wakil', () {
    final untouched = ThemeData(
      useMaterial3: true,
      colorScheme: lightColorScheme,
    ).textTheme;

    expect(lightTheme.textTheme, untouched);
    expect(lightTheme.textTheme.bodyLarge?.fontFamily, isNot('Cairo'));
  });

  test('component text slots name Cairo styles', () {
    final none = <WidgetState>{};
    expect(
      lightTheme.filledButtonTheme.style!.textStyle!.resolve(none)!.fontFamily,
      'Cairo',
    );
    expect(
      lightTheme.outlinedButtonTheme.style!.textStyle!
          .resolve(none)!
          .fontFamily,
      'Cairo',
    );
    expect(
      lightTheme.textButtonTheme.style!.textStyle!.resolve(none)!.fontFamily,
      'Cairo',
    );
    expect(lightTheme.inputDecorationTheme.hintStyle!.fontFamily, 'Cairo');
    expect(
      lightTheme.navigationBarTheme.labelTextStyle!.resolve(none)!.fontFamily,
      'Cairo',
    );
    expect(lightTheme.appBarTheme.titleTextStyle!.fontFamily, 'Cairo');
    expect(lightTheme.chipTheme.labelStyle!.fontFamily, 'Cairo');
  });

  test('buttons keep a 48 dp tap target', () {
    for (final style in [
      lightTheme.filledButtonTheme.style!,
      lightTheme.outlinedButtonTheme.style!,
      lightTheme.textButtonTheme.style!,
      lightTheme.iconButtonTheme.style!,
    ]) {
      expect(style.tapTargetSize, MaterialTapTargetSize.padded);
    }
  });

  test('fields have a 3:1 boundary and a 48 dp height', () {
    final input = lightTheme.inputDecorationTheme;
    expect(
      (input.enabledBorder! as OutlineInputBorder).borderSide.color,
      AppColors.grey400,
    );
    expect(
      (input.focusedBorder! as OutlineInputBorder).borderSide.color,
      AppColors.blue600,
    );
    expect(input.constraints!.minHeight, 48);
  });

  test('the navigation bar draws no indicator and no ripple', () {
    final nav = lightTheme.navigationBarTheme;
    expect(nav.height, 72);
    expect(nav.indicatorColor, Colors.transparent);
    expect(
      nav.overlayColor!.resolve({WidgetState.pressed}),
      Colors.transparent,
    );
  });

  test('text buttons use the 700 shade so they read on the grey page', () {
    expect(
      lightTheme.textButtonTheme.style!.foregroundColor!.resolve({}),
      AppColors.blue700,
    );
  });

  test('field error text reads on the grey page', () {
    expect(
      contrastRatio(
        lightTheme.inputDecorationTheme.errorStyle!.color!,
        lightColorScheme.surface,
      ),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('a field error wraps instead of cutting off', () {
    expect(lightTheme.inputDecorationTheme.errorMaxLines, 3);
  });

  test('a field helper wraps instead of cutting off', () {
    expect(lightTheme.inputDecorationTheme.helperMaxLines, 3);
  });

  test('the app bar has one height and a bottom border', () {
    expect(lightTheme.appBarTheme.toolbarHeight, 58);
    expect(lightTheme.appBarTheme.shape, isA<Border>());
  });
}
