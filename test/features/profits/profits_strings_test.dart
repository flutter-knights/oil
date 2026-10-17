import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/features/profits/model/profit_period.dart';
import 'package:oil/features/profits/view/widgets/profit_text.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));
  final today = DateTime(2026, 9, 25);

  setUpAll(() async => initializeDateFormatting());

  test('the periods are labelled يوم · أسبوع · شهر', () {
    expect(
      [for (final period in ProfitPeriod.values) period.label(ar)],
      ['يوم', 'أسبوع', 'شهر'],
    );
    expect(
      [for (final period in ProfitPeriod.values) period.label(en)],
      ['Day', 'Week', 'Month'],
    );
  });

  test('each period names its own arrows', () {
    expect(
      [
        for (final period in ProfitPeriod.values)
          (period.previousTooltip(ar), period.nextTooltip(ar)),
      ],
      [
        ('اليوم اللي قبله', 'اليوم اللي بعده'),
        ('الأسبوع اللي قبله', 'الأسبوع اللي بعده'),
        ('الشهر اللي قبله', 'الشهر اللي بعده'),
      ],
    );
  });

  test(
    'a period\'s title says today, this week or this month, else its date',
    () {
      String title(ProfitPeriod period, DateTime start, [String lc = 'ar']) =>
          period.title(lc == 'ar' ? ar : en, lc, start, today: today);

      expect(
        [
          title(ProfitPeriod.day, DateTime(2026, 9, 25)),
          title(ProfitPeriod.day, DateTime(2026, 9, 24)),
          title(ProfitPeriod.day, DateTime(2026, 9, 15)),
          title(ProfitPeriod.week, DateTime(2026, 9, 19)),
          title(ProfitPeriod.week, DateTime(2026, 9, 12)),
          title(ProfitPeriod.month, DateTime(2026, 9)),
          title(ProfitPeriod.month, DateTime(2026, 8)),
        ],
        [
          'النهارده',
          'امبارح',
          '15 سبتمبر',
          'الأسبوع ده',
          'أسبوع 12 سبتمبر',
          'الشهر ده',
          'أغسطس 2026',
        ],
      );
      expect(
        [
          title(ProfitPeriod.week, DateTime(2026, 9, 19), 'en'),
          title(ProfitPeriod.week, DateTime(2026, 9, 12), 'en'),
          title(ProfitPeriod.month, DateTime(2026, 9), 'en'),
          title(ProfitPeriod.month, DateTime(2026, 8), 'en'),
        ],
        ['This week', 'Week of 12 September', 'This month', 'August 2026'],
      );
    },
  );

  test('a period\'s subtitle is its date, or its first and last day', () {
    expect(
      [
        ProfitPeriod.day.subtitle(ar, 'ar', DateTime(2026, 9, 25)),
        ProfitPeriod.week.subtitle(ar, 'ar', DateTime(2026, 9, 19)),
        ProfitPeriod.week.subtitle(ar, 'ar', DateTime(2026, 9, 26)),
        ProfitPeriod.week.subtitle(ar, 'ar', DateTime(2026, 12, 26)),
        ProfitPeriod.month.subtitle(ar, 'ar', DateTime(2026, 8)),
        ProfitPeriod.month.subtitle(ar, 'ar', DateTime(2027, 2)),
      ],
      [
        'الجمعة 25 سبتمبر 2026',
        '19 سبتمبر – 25 سبتمبر 2026',
        '26 سبتمبر – 2 أكتوبر 2026',
        '26 ديسمبر – 1 يناير 2027',
        '1 أغسطس – 31 أغسطس 2026',
        '1 فبراير – 28 فبراير 2027',
      ],
    );
    expect(
      ProfitPeriod.week.subtitle(en, 'en', DateTime(2026, 9, 19)),
      '19 September – 25 September 2026',
    );
  });

  test('the profits screen and home read in Egyptian Arabic', () {
    expect(
      [
        ar.profitsLoss,
        ar.homeProfit,
        ar.homeLoss,
        ar.periodDay,
        ar.periodWeek,
        ar.periodMonth,
        ar.thisWeek,
      ],
      [
        'خسارة',
        'صافي ربح النهارده',
        'خسارة النهارده',
        'يوم',
        'أسبوع',
        'شهر',
        'الأسبوع ده',
      ],
    );
    expect(
      [ar.previousWeek, ar.nextWeek, ar.previousMonth, ar.nextMonth],
      [
        'الأسبوع اللي قبله',
        'الأسبوع اللي بعده',
        'الشهر اللي قبله',
        'الشهر اللي بعده',
      ],
    );
    expect(ar.weekOf('12 سبتمبر'), 'أسبوع 12 سبتمبر');
    expect(
      ar.periodRange('19 سبتمبر', '25 سبتمبر 2026'),
      '19 سبتمبر – 25 سبتمبر 2026',
    );
    expect(
      ar.profitsDayLine('1,200', '50'),
      'ربح المبيعات 1,200 · المصروفات 50',
    );
  });

  test('the profits screen and home read in English', () {
    expect(
      [
        en.profitsLoss,
        en.homeProfit,
        en.homeLoss,
        en.periodDay,
        en.periodWeek,
        en.periodMonth,
        en.thisWeek,
      ],
      [
        'Loss',
        "Today's net profit",
        "Today's loss",
        'Day',
        'Week',
        'Month',
        'This week',
      ],
    );
    expect(
      [en.previousWeek, en.nextWeek, en.previousMonth, en.nextMonth],
      ['Previous week', 'Next week', 'Previous month', 'Next month'],
    );
    expect(en.weekOf('12 September'), 'Week of 12 September');
    expect(
      en.profitsDayLine('1,200', '50'),
      'Sales profit 1,200 · Expenses 50',
    );
  });

  test('the screen reuses the profit file\'s words', () {
    expect(
      [
        ar.exportProfits,
        ar.exportNet,
        ar.exportSalesProfit,
        ar.exportExpenses,
        ar.exportDaily,
        ar.cost,
        ar.navSales,
      ],
      [
        'الأرباح',
        'الصافي',
        'ربح المبيعات',
        'المصروفات',
        'ملخص يومي',
        'التكلفة',
        'المبيعات',
      ],
    );
  });
}
