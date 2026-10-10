import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/divided_list.dart';
import '../../model/backup_copy.dart';
import 'backup_text.dart';

Future<BackupCopy?> showBackupCopiesSheet(
  BuildContext context, {
  required List<BackupCopy> copies,
  required DateTime today,
}) {
  final l10n = context.l10n;
  final languageCode = context.locale;
  return showAppBottomSheet<BackupCopy>(
    context: context,
    builder: (sheetContext) => AppBottomSheet(
      title: l10n.backupChoose,
      icon: AppIcons.restore,
      child: DividedList(
        children: [
          for (final copy in copies)
            AppListTile(
              title: backupWhen(
                l10n,
                languageCode,
                copy.createdAt,
                today: today,
              ),
              onTap: () => Navigator.of(sheetContext).pop(copy),
            ),
        ],
      ),
    ),
  );
}
