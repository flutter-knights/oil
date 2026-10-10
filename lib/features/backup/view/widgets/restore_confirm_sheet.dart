import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../model/backup_copy.dart';
import 'backup_text.dart';

Future<bool?> showRestoreConfirmSheet(
  BuildContext context,
  BackupCopy copy, {
  required DateTime today,
  required bool pending,
}) {
  final l10n = context.l10n;
  return showAppBottomSheet<bool>(
    context: context,
    builder: (sheetContext) => AppBottomSheet(
      title: l10n.restoreConfirmTitle,
      subtitle: backupWhen(l10n, context.locale, copy.createdAt, today: today),
      icon: AppIcons.warning,
      tone: AppTone.warning,
      footer: FormFooter(
        decorated: false,
        onPrimary: () => Navigator.of(sheetContext).pop(true),
        primaryLabel: l10n.backupRestore,
        onSecondary: () => Navigator.of(sheetContext).pop(false),
        secondaryLabel: l10n.cancel,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s8,
        children: [
          Text(
            l10n.restoreConfirmBody,
            style: TS.regular13.copyWith(
              color: sheetContext.colorScheme.onSurfaceVariant,
            ),
          ),
          if (pending)
            Text(
              l10n.restorePendingWarning,
              style: TS.regular13.copyWith(color: AppTone.danger.colors.color),
            ),
        ],
      ),
    ),
  );
}
