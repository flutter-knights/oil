import 'package:flutter/material.dart';

import '../../../../core/constants/locale_info.dart';
import '../../../../core/presentation/utils/relative_day.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/period_navigator.dart';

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
    return PeriodNavigator(
      title: relativeDay(l10n, context.locale, day, today: today),
      subtitle: AppFormat.date(day, context.locale),
      previousTooltip: l10n.previousDay,
      nextTooltip: l10n.nextDay,
      onPrevious: onPrevious,
      onNext: DateUtils.isSameDay(day, today) ? null : onNext,
    );
  }
}
