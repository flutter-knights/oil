import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_radii.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/presentation/utils/relative_day.dart';
import '../../../../core/utils/app_format.dart';

class BackupStatusChip extends StatelessWidget {
  final DateTime at;
  final DateTime today;

  const BackupStatusChip({super.key, required this.at, required this.today});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final languageCode = context.locale;
    final foreground = context.colorScheme.onPrimary;
    final when = DateUtils.isSameDay(at, today)
        ? AppFormat.time(at, languageCode)
        : relativeDay(l10n, languageCode, at, today: today);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s12,
        vertical: AppSpacing.s6,
      ),
      decoration: BoxDecoration(
        color: AppColors.blue700,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.s6,
        children: [
          Icon(AppIcons.backup, size: 16, color: foreground),
          Flexible(
            child: Text(
              l10n.backupPill(when),
              style: TS.medium12.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}
