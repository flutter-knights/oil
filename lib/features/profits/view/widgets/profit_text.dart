import '../../../../core/presentation/utils/relative_day.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../model/profit_period.dart';

extension ProfitPeriodText on ProfitPeriod {
  String label(AppLocalizations l10n) => switch (this) {
    ProfitPeriod.day => l10n.periodDay,
    ProfitPeriod.week => l10n.periodWeek,
    ProfitPeriod.month => l10n.periodMonth,
  };

  String previousTooltip(AppLocalizations l10n) => switch (this) {
    ProfitPeriod.day => l10n.previousDay,
    ProfitPeriod.week => l10n.previousWeek,
    ProfitPeriod.month => l10n.previousMonth,
  };

  String nextTooltip(AppLocalizations l10n) => switch (this) {
    ProfitPeriod.day => l10n.nextDay,
    ProfitPeriod.week => l10n.nextWeek,
    ProfitPeriod.month => l10n.nextMonth,
  };

  String title(
    AppLocalizations l10n,
    String languageCode,
    DateTime start, {
    required DateTime today,
  }) {
    final current = start == startOf(today);
    return switch (this) {
      ProfitPeriod.day => relativeDay(l10n, languageCode, start, today: today),
      ProfitPeriod.week =>
        current
            ? l10n.thisWeek
            : l10n.weekOf(AppFormat.dayMonth(start, languageCode)),
      ProfitPeriod.month =>
        current ? l10n.homeThisMonth : AppFormat.monthYear(start, languageCode),
    };
  }

  String subtitle(AppLocalizations l10n, String languageCode, DateTime start) {
    if (this == ProfitPeriod.day) return AppFormat.date(start, languageCode);
    final next = shift(start, 1);
    final last = DateTime(next.year, next.month, next.day - 1);
    return l10n.periodRange(
      AppFormat.dayMonth(start, languageCode),
      AppFormat.dayMonthYear(last, languageCode),
    );
  }
}
