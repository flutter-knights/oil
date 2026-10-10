import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../model/backup_copy.dart';
import 'backup_text.dart';

Future<bool?> showFoundCopiesSheet(
  BuildContext context,
  BackupCopy latest, {
  required DateTime today,
}) {
  final l10n = context.l10n;
  final when = backupWhen(l10n, context.locale, latest.createdAt, today: today);
  return showAppBottomSheet<bool>(
    context: context,
    builder: (sheetContext) => AppBottomSheet(
      title: l10n.backupFoundTitle,
      icon: AppIcons.backup,
      tone: AppTone.info,
      footer: FormFooter(
        decorated: false,
        onPrimary: () => Navigator.of(sheetContext).pop(true),
        primaryLabel: l10n.backupRestore,
        onSecondary: () => Navigator.of(sheetContext).pop(false),
        secondaryLabel: l10n.backupThisPhone,
      ),
      child: Text(
        l10n.backupFoundBody(when),
        style: TS.regular13.copyWith(
          color: sheetContext.colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}
