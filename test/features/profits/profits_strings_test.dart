import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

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
