import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/custom_elevated_button.dart';
import '../../../products/model/oil_change.dart';
import '../../model/reminder.dart';
import 'reminder_text.dart';

class ReminderTile extends StatelessWidget {
  final Reminder reminder;
  final DateTime today;
  final VoidCallback onMenu;
  final VoidCallback? onAction;

  const ReminderTile({
    super.key,
    required this.reminder,
    required this.today,
    required this.onMenu,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final oil = reminder.oilLabel;
    final plate = reminder.plateText;
    final saleId = reminder.saleId;
    final days = daysBetween(today, reminder.remindOn);
    return Row(
      spacing: AppSpacing.s10,
      children: [
        Expanded(
          child: AppListTile(
            title: reminder.name,
            subtitle: [
              if (reminder.kind == OilKind.gearbox) l10n.reminderGearboxTag,
              if (oil.isNotEmpty) oil,
              saleId != null ? l10n.invoiceTitle(saleId) : l10n.reminderOwnOil,
              if (plate != null) AppFormat.isolate(plate),
            ].join(' · '),
            meta: Align(
              alignment: AlignmentDirectional.centerStart,
              child: reminder.sentAt == null
                  ? CustomBadge(
                      text: reminder.dueText(l10n, today),
                      tone: switch (days) {
                        < 0 => AppTone.danger,
                        0 => AppTone.warning,
                        _ => AppTone.info,
                      },
                    )
                  : CustomBadge(
                      text: l10n.reminderNotified,
                      tone: AppTone.neutral,
                    ),
            ),
            showChevron: false,
            onTap: onMenu,
            onLongPress: onMenu,
          ),
        ),
        CustomElevatedButton(
          variant: ButtonVariant.tonal,
          size: ButtonSize.compact,
          tone: reminder.canSend ? AppTone.success : null,
          icon: reminder.canSend ? AppIcons.whatsapp : AppIcons.phone,
          onPressed: onAction,
          child: Text(reminder.canSend ? l10n.whatsapp : l10n.reminderAddPhone),
        ),
      ],
    );
  }
}
