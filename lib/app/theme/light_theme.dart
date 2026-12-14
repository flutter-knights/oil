import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radii.dart';
import 'app_spacing.dart';
import 'app_tone.dart';
import 'color_scheme.dart';
import 'typography_styles.dart';

final _buttonShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(AppRadii.button),
);

const _buttonPadding = EdgeInsetsDirectional.symmetric(
  horizontal: AppSpacing.s16,
);

OutlineInputBorder _inputBorder(Color color, [double width = 1]) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadii.field),
    borderSide: BorderSide(color: color, width: width),
  );
}

final ThemeData lightTheme = ThemeData(
  useMaterial3: true,
  colorScheme: lightColorScheme,
  scaffoldBackgroundColor: lightColorScheme.surface,
  appBarTheme: AppBarThemeData(
    backgroundColor: AppColors.white,
    foregroundColor: AppColors.grey950,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: false,
    toolbarHeight: 58,
    titleSpacing: AppSpacing.s16,
    actionsPadding: const EdgeInsetsDirectional.only(end: AppSpacing.s16),
    titleTextStyle: TS.bold19.copyWith(color: AppColors.grey950),
    shape: Border(bottom: BorderSide(color: lightColorScheme.outlineVariant)),
  ),
  cardTheme: CardThemeData(
    color: AppColors.white,
    elevation: 0,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.card),
      side: const BorderSide(color: AppColors.grey200),
    ),
  ),
  dividerTheme: const DividerThemeData(
    color: AppColors.grey200,
    thickness: 1,
    space: 1,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      textStyle: TS.bold13,
      padding: _buttonPadding,
      shape: _buttonShape,
      minimumSize: const Size(0, 40),
      tapTargetSize: MaterialTapTargetSize.padded,
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      backgroundColor: AppColors.white,
      foregroundColor: AppColors.grey950,
      side: BorderSide(color: lightColorScheme.outline),
      textStyle: TS.bold13,
      padding: _buttonPadding,
      shape: _buttonShape,
      minimumSize: const Size(0, 40),
      tapTargetSize: MaterialTapTargetSize.padded,
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.blue700,
      textStyle: TS.bold13,
      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpacing.s8),
      shape: _buttonShape,
      minimumSize: const Size(0, 40),
      tapTargetSize: MaterialTapTargetSize.padded,
    ),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: AppTone.info.colors.container,
    selectedColor: AppTone.info.colors.solid,
    showCheckmark: false,
    side: BorderSide.none,
    shape: const StadiumBorder(),
    padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpacing.s6),
    labelStyle: TS.regular13.copyWith(
      color: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppTone.info.colors.onSolid
            : AppTone.info.colors.onContainer,
      ),
    ),
  ),
  iconButtonTheme: IconButtonThemeData(
    style: IconButton.styleFrom(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.field),
      ),
      tapTargetSize: MaterialTapTargetSize.padded,
    ),
  ),
  inputDecorationTheme: InputDecorationThemeData(
    filled: true,
    fillColor: AppColors.white,
    constraints: const BoxConstraints(minHeight: 48),
    contentPadding: const EdgeInsetsDirectional.symmetric(
      horizontal: AppSpacing.s12,
      vertical: AppSpacing.s12,
    ),
    hintStyle: TS.regular13.copyWith(color: lightColorScheme.onSurfaceVariant),
    helperStyle: TS.regular11.copyWith(
      color: lightColorScheme.onSurfaceVariant,
    ),
    errorStyle: TS.regular11.copyWith(color: AppTone.danger.colors.color),
    helperMaxLines: 3,
    errorMaxLines: 3,
    prefixIconColor: lightColorScheme.onSurfaceVariant,
    suffixIconColor: lightColorScheme.onSurfaceVariant,
    border: _inputBorder(lightColorScheme.outline),
    enabledBorder: _inputBorder(lightColorScheme.outline),
    focusedBorder: _inputBorder(lightColorScheme.primary, 1.5),
    errorBorder: _inputBorder(lightColorScheme.error),
    focusedErrorBorder: _inputBorder(lightColorScheme.error, 1.5),
    disabledBorder: _inputBorder(lightColorScheme.outlineVariant),
  ),
  navigationBarTheme: NavigationBarThemeData(
    height: 72,
    backgroundColor: AppColors.white,
    elevation: 0,
    surfaceTintColor: Colors.transparent,
    indicatorColor: Colors.transparent,
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? TS.semi11.copyWith(color: lightColorScheme.primary)
          : TS.medium11.copyWith(color: lightColorScheme.onSurfaceVariant),
    ),
    iconTheme: WidgetStateProperty.resolveWith(
      (states) => IconThemeData(
        size: 22,
        color: states.contains(WidgetState.selected)
            ? lightColorScheme.primary
            : lightColorScheme.onSurfaceVariant,
      ),
    ),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: AppColors.white,
    modalBackgroundColor: AppColors.white,
    surfaceTintColor: Colors.transparent,
    showDragHandle: false,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card)),
    ),
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: AppColors.blue600,
    linearTrackColor: AppColors.grey200,
  ),
);
