import 'package:flutter/material.dart';

import 'app_colors.dart';

const lightColorScheme = ColorScheme(
  brightness: Brightness.light,
  primary: AppColors.blue600,
  onPrimary: AppColors.white,
  primaryContainer: AppColors.blue100,
  onPrimaryContainer: AppColors.blue600,
  secondary: AppColors.blue600,
  onSecondary: AppColors.white,
  secondaryContainer: AppColors.blue100,
  onSecondaryContainer: AppColors.blue600,
  tertiary: AppColors.green700,
  onTertiary: AppColors.white,
  tertiaryContainer: AppColors.green050,
  onTertiaryContainer: AppColors.grey950,
  error: AppColors.red600,
  onError: AppColors.white,
  errorContainer: AppColors.red050,
  onErrorContainer: AppColors.red600,
  surface: AppColors.grey050,
  onSurface: AppColors.grey950,
  surfaceContainerLowest: AppColors.white,
  surfaceContainerLow: AppColors.white,
  surfaceContainer: AppColors.white,
  surfaceContainerHigh: AppColors.white,
  surfaceContainerHighest: AppColors.white,
  onSurfaceVariant: AppColors.grey500,
  outline: AppColors.grey200,
  outlineVariant: AppColors.grey200,
);

extension ColorSchemeExtension on BuildContext {
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
}
