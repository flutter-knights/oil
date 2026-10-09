import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/presentation/utils/relative_day.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));
  final today = DateTime(2026, 9, 25);

  setUpAll(() async {
    await initializeDateFormatting();
  });

  test('any time today reads «النهارده»', () {
    expect(
      relativeDay(ar, 'ar', DateTime(2026, 9, 25), today: today),
      'النهارده',
    );
    expect(
      relativeDay(ar, 'ar', DateTime(2026, 9, 25, 23, 59), today: today),
      'النهارده',
    );
    expect(
      relativeDay(en, 'en', DateTime(2026, 9, 25, 11), today: today),
      'Today',
    );
  });

  test('any time the day before reads «امبارح»', () {
    expect(
      relativeDay(ar, 'ar', DateTime(2026, 9, 24, 0, 1), today: today),
      'امبارح',
    );
    expect(
      relativeDay(en, 'en', DateTime(2026, 9, 24, 18), today: today),
      'Yesterday',
    );
  });

  test('an older day reads its day and month', () {
    expect(
      relativeDay(ar, 'ar', DateTime(2026, 9, 15, 11), today: today),
      '15 سبتمبر',
    );
    expect(
      relativeDay(en, 'en', DateTime(2026, 9, 23), today: today),
      '23 September',
    );
  });

  test('yesterday crosses a month and a year', () {
    expect(
      relativeDay(ar, 'ar', DateTime(2026, 9, 30), today: DateTime(2026, 10)),
      'امبارح',
    );
    expect(
      relativeDay(ar, 'ar', DateTime(2026, 12, 31), today: DateTime(2027)),
      'امبارح',
    );
    expect(
      relativeDay(ar, 'ar', DateTime(2026, 12, 30), today: DateTime(2027)),
      '30 ديسمبر',
    );
  });
}
