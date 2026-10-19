import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('the debtors caption takes every Arabic plural form', () {
    expect(ar.homeDebtors(0), 'مفيش ديون');
    expect(ar.homeDebtors(1), 'على عميل واحد');
    expect(ar.homeDebtors(2), 'على عميلين');
    expect(ar.homeDebtors(3), 'على 3 عملاء');
    expect(ar.homeDebtors(11), 'على 11 عميل');
    expect(ar.homeDebtors(100), 'على 100 عميل');
  });

  test('the debtors caption reads in English', () {
    expect(en.homeDebtors(0), 'No debts');
    expect(en.homeDebtors(1), '1 customer owes');
    expect(en.homeDebtors(2), '2 customers owe');
  });

  test('the threshold badge names the threshold', () {
    expect(ar.lowStockMin(3), 'الحد 3');
    expect(en.lowStockMin(3), 'Min 3');
  });

  test('the home-extras rows read in Egyptian Arabic', () {
    expect(
      [
        ar.homeTopDebtors,
        ar.homeTodaySoFar,
        ar.homeMonthVsLast,
        ar.homeMonthSame,
      ],
      [
        'أكتر ناس عليهم فلوس',
        'النهارده لحد دلوقتي',
        'الشهر ده مقابل اللي فات',
        'زي اللي فات',
      ],
    );
    expect(ar.homeCashDebt('1,200', '950'), 'كاش 1,200 · آجل 950');
    expect(ar.homeLastMonth('3,400'), 'الشهر اللي فات 3,400');
    expect(ar.homeMonthUp('1,200'), 'أكتر بـ 1,200');
    expect(ar.homeMonthDown('1,200'), 'أقل بـ 1,200');
  });

  test('the home-extras rows read in English', () {
    expect(
      [
        en.homeTopDebtors,
        en.homeTodaySoFar,
        en.homeMonthVsLast,
        en.homeMonthSame,
      ],
      [
        'Who owes the most',
        'Today so far',
        'This month vs last',
        'Same as last month',
      ],
    );
    expect(en.homeCashDebt('1,200', '950'), 'Cash 1,200 · Deferred 950');
    expect(en.homeLastMonth('3,400'), 'Last month 3,400');
    expect(en.homeMonthUp('1,200'), 'Up 1,200');
    expect(en.homeMonthDown('1,200'), 'Down 1,200');
  });
}
