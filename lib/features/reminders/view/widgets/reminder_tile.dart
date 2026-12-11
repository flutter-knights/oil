import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/custom_icon_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../products/model/oil_change.dart';
import '../../model/reminders.dart';
import 'reminder_text.dart';

class ReminderTile extends StatelessWidget {
  final Reminder reminder;
  final DateTime today;
  final bool recent;
  final VoidCallback onMenu;
  final VoidCallback onSend;

  const ReminderTile({
    super.key,
    required this.reminder,
    required this.today,
    this.recent = false,
    required this.onMenu,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.locale;
    final caption = TS.regular12.copyWith(
      color: context.colorScheme.onSurfaceVariant,
    );
    final plate = reminder.plate;
    final dueLine = reminder.status == OilStatus.late
        ? l10n.reminderWasDueAround(AppFormat.dayMonth(reminder.due, locale))
        : l10n.reminderDueAround(AppFormat.dayMonth(reminder.due, locale));
    final send = l10n.reminderSend(AppFormat.isolate(reminder.name));
    return MergeSemantics(
      child: Semantics(
        customSemanticsActions: {
          if (reminder.canSend) CustomSemanticsAction(label: send): onSend,
        },
        child: AppListTile(
          title: reminder.name,
          badge: recent ? null : _badge(l10n, locale),
          subtitle: plate == null ? null : AppFormat.isolate(plate),
          meta: Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (recent) _badge(l10n, locale),
              Text(
                l10n.reminderEvery(l10n.reminderMonths(reminder.months)),
                style: caption,
              ),
              if (reminder.ownGap) Text(l10n.reminderOwnRhythm, style: caption),
              Text(
                l10n.reminderLastChange(
                  AppFormat.dayMonth(reminder.lastVisit, locale),
                ),
                style: caption,
              ),
              Text(dueLine, style: caption),
            ],
          ),
          trailing: reminder.canSend
              ? CustomIconButton(
                  icon: AppIcons.whatsapp,
                  tooltip: send,
                  tone: AppTone.success,
                  size: 48,
                  onTap: onSend,
                )
              : null,
          onTap: onMenu,
          onLongPress: onMenu,
        ),
      ),
    );
  }

  CustomBadge _badge(AppLocalizations l10n, String locale) {
    if (!reminder.canSend) {
      return CustomBadge(
        text: l10n.reminderStatusNoPhone,
        tone: AppTone.neutral,
        icon: AppIcons.phoneOff,
      );
    }
    final at = reminder.remindedAt;
    if (recent && at != null) {
      return CustomBadge(
        text: daysUntil(today, at) == 0
            ? l10n.reminderStatusRemindedToday
            : l10n.reminderStatusReminded(AppFormat.dayMonth(at, locale)),
        tone: AppTone.neutral,
        icon: AppIcons.clock,
      );
    }
    return switch (reminder.status) {
      OilStatus.late => CustomBadge(
        text: l10n.reminderStatusLate,
        tone: AppTone.danger,
        icon: AppIcons.warning,
      ),
      OilStatus.due => CustomBadge(
        text: l10n.reminderStatusDue,
        tone: AppTone.warning,
        icon: AppIcons.droplet,
      ),
      _ => CustomBadge(
        text: l10n.reminderStatusSoon,
        tone: AppTone.info,
        icon: AppIcons.calendar,
      ),
    };
  }
}
