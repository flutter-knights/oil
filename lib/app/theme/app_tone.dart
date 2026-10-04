import 'package:flutter/material.dart';

import 'app_colors.dart';

enum AppTone { neutral, info, success, warning, danger }

typedef ToneColors = ({
  Color color,
  Color solid,
  Color onSolid,
  Color container,
  Color onContainer,
  Color border,
});

extension AppToneColors on AppTone {
  ToneColors get colors => switch (this) {
    AppTone.neutral => const (
      color: AppColors.grey500,
      solid: AppColors.grey500,
      onSolid: AppColors.white,
      container: AppColors.grey050,
      onContainer: AppColors.grey950,
      border: AppColors.grey200,
    ),
    AppTone.info => const (
      color: AppColors.blue700,
      solid: AppColors.blue600,
      onSolid: AppColors.white,
      container: AppColors.blue100,
      onContainer: AppColors.blue700,
      border: AppColors.blue100,
    ),
    AppTone.success => const (
      color: AppColors.green700,
      solid: AppColors.green700,
      onSolid: AppColors.white,
      container: AppColors.green050,
      onContainer: AppColors.grey950,
      border: AppColors.green050,
    ),
    AppTone.warning => const (
      color: AppColors.amber700,
      solid: AppColors.amber700,
      onSolid: AppColors.white,
      container: AppColors.amber050,
      onContainer: AppColors.amber700,
      border: AppColors.amber200,
    ),
    AppTone.danger => const (
      color: AppColors.red700,
      solid: AppColors.red600,
      onSolid: AppColors.white,
      container: AppColors.red050,
      onContainer: AppColors.red700,
      border: AppColors.red200,
    ),
  };
}
