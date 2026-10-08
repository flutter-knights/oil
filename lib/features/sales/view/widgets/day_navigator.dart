import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/custom_icon_button.dart';
import '../../../../core/widgets/section_card.dart';

class DayNavigator extends StatelessWidget {
  final DateTime day;
  final DateTime today;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  const DayNavigator({
    super.key,
    required this.day,
    required this.today,
    required this.onPrevious,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final isToday = DateUtils.isSameDay(day, today);
    final title = isToday
        ? l10n.dayToday
        : DateUtils.isSameDay(day, DateUtils.addDaysToDate(today, -1))
        ? l10n.dayYesterday
        : AppFormat.dayMonth(day, context.locale);
    return SectionCard(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
      child: Row(
        children: [
          CustomIconButton(
            icon: AppIcons.back,
            tooltip: l10n.previousDay,
            style: CustomIconButtonStyle.neutral,
            onTap: onPrevious,
          ),
          Expanded(
            child: MergeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TS.bold15.copyWith(color: scheme.onSurface),
                  ),
                  Text(
                    AppFormat.date(day, context.locale),
                    textAlign: TextAlign.center,
                    style: TS.regular12.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          CustomIconButton(
            icon: AppIcons.forward,
            tooltip: l10n.nextDay,
            style: CustomIconButtonStyle.neutral,
            onTap: isToday ? null : onNext,
          ),
        ],
      ),
    );
  }
}
