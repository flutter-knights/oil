import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/app_switch_tile.dart';
import '../../../../core/widgets/choice_chips.dart';
import '../../../../core/widgets/custom_elevated_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../products/model/oil_change.dart';
import '../../model/reminder.dart';

class ReminderChoices extends StatelessWidget {
  final OilKind kind;
  final bool on;
  final ValueChanged<bool>? onToggled;
  final ReminderSpan? span;
  final ValueChanged<ReminderSpan> onSpan;
  final DateTime? remindOn;
  final DateTime? pickedDay;
  final DateTime changedOn;
  final ValueChanged<DateTime> onDayPicked;

  const ReminderChoices({
    super.key,
    required this.kind,
    required this.on,
    required this.onToggled,
    required this.span,
    required this.onSpan,
    required this.remindOn,
    required this.pickedDay,
    required this.changedOn,
    required this.onDayPicked,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final picked = pickedDay;
    final due = remindOn;
    final toggled = onToggled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s8,
      children: [
        if (toggled != null)
          AppSwitchTile(
            title: switch (kind) {
              OilKind.engine => l10n.reminderSwitch,
              OilKind.gearbox => l10n.reminderSwitchGearbox,
            },
            value: on,
            onChanged: toggled,
          ),
        if (on || toggled == null) ...[
          ChoiceChips<ReminderSpan>(
            options: [
              for (final option in ReminderSpan.values)
                (option, _label(l10n, option)),
            ],
            selected: span,
            onSelected: onSpan,
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: CustomElevatedButton(
              variant: ButtonVariant.tonal,
              tone: AppTone.neutral,
              icon: AppIcons.calendar,
              onPressed: () => _pick(context),
              child: Text(
                picked == null
                    ? l10n.reminderPickDay
                    : AppFormat.dayMonth(due ?? picked, context.locale),
              ),
            ),
          ),
          if (due != null)
            Text(
              l10n.reminderDueLine(AppFormat.dayMonth(due, context.locale)),
              style: TS.regular12.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ],
    );
  }

  Future<void> _pick(BuildContext context) async {
    final firstDay = reminderFirstDay(changedOn);
    final lastDay = reminderLastDay(changedOn);
    final wanted = remindOn ?? firstDay;
    final day = await showDatePicker(
      context: context,
      initialDate: wanted.isBefore(firstDay)
          ? firstDay
          : wanted.isAfter(lastDay)
          ? lastDay
          : wanted,
      firstDate: firstDay,
      lastDate: lastDay,
    );
    if (day != null) onDayPicked(day);
  }

  String _label(AppLocalizations l10n, ReminderSpan span) => switch (span) {
    ReminderSpan.twoWeeks => l10n.reminderSpanTwoWeeks,
    ReminderSpan.year => l10n.reminderSpanYear,
    _ => l10n.reminderSpanMonths(span.months),
  };
}
