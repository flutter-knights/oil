import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../model/reminders.dart';

enum ReminderExit { elsewhere, snooze, stop }

Future<ReminderExit?> showReminderExitsSheet(
  BuildContext context,
  Reminder reminder,
  DateTime back,
) {
  final l10n = context.l10n;
  final locale = context.locale;
  final plate = reminder.plate;
  return showAppBottomSheet<ReminderExit>(
    context: context,
    builder: (sheetContext) {
      void pop(ReminderExit exit) => Navigator.of(sheetContext).pop(exit);
      return AppBottomSheet(
        title: reminder.name,
        subtitle: [
          ?(plate == null ? null : AppFormat.isolate(plate)),
          l10n.reminderLastChange(
            AppFormat.dayMonth(reminder.lastVisit, locale),
          ),
        ].join(' · '),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppListTile(
              title: l10n.reminderExitElsewhere,
              subtitle: l10n.reminderExitElsewhereHint,
              showChevron: false,
              onTap: () => pop(ReminderExit.elsewhere),
            ),
            AppListTile(
              title: l10n.reminderExitSnooze,
              subtitle: l10n.reminderExitSnoozeHint(
                AppFormat.dayMonth(back, locale),
              ),
              showChevron: false,
              onTap: () => pop(ReminderExit.snooze),
            ),
            AppListTile(
              title: l10n.reminderExitStop,
              subtitle: l10n.reminderExitStopHint,
              showChevron: false,
              onTap: () => pop(ReminderExit.stop),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(top: AppSpacing.s8),
              child: Text(
                l10n.reminderExitsNote,
                style: TS.regular12.copyWith(
                  color: sheetContext.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
