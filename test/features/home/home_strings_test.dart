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
}
