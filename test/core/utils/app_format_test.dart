import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_custom.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/date_symbols.dart';
import 'package:intl/date_time_patterns.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/core/utils/money.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
  });

  group('decimal', () {
    test('groups thousands with a Latin comma', () {
      expect(AppFormat.decimal(12400), '12,400');
      expect(AppFormat.decimal(1234567), '1,234,567');
    });

    test('handles zero and negatives', () {
      expect(AppFormat.decimal(0), '0');
      expect(AppFormat.decimal(-2), '-2');
    });

    test('keeps a decimal fraction', () {
      expect(AppFormat.decimal(1234.5), '1,234.5');
    });

    test('never emits Arabic-Indic digits', () {
      expect(RegExp(r'[٠-٩]').hasMatch(AppFormat.decimal(12400)), isFalse);
    });
  });

  group('date', () {
    final friday = DateTime(2026, 9, 25);

    test('Arabic uses Arabic names with Latin digits and no comma', () {
      expect(AppFormat.date(friday, 'ar'), 'الجمعة 25 سبتمبر 2026');
    });

    test('English reads naturally', () {
      expect(AppFormat.date(friday, 'en'), 'Friday 25 September 2026');
    });

    test('an unsupported language code falls back to Arabic', () {
      expect(AppFormat.date(friday, 'fr'), AppFormat.date(friday, 'ar'));
    });

    test('never emits Arabic-Indic digits', () {
      expect(RegExp(r'[٠-٩]').hasMatch(AppFormat.date(friday, 'ar')), isFalse);
    });
  });

  group('money', () {
    test('whole pounds drop the fraction', () {
      expect(AppFormat.money(const Money.pounds(12400)), '12,400');
      expect(AppFormat.money(Money.zero), '0');
    });

    test('piasters keep two decimals', () {
      expect(AppFormat.money(const Money(36750)), '367.50');
      expect(AppFormat.money(const Money(5)), '0.05');
    });

    test('a negative keeps its sign first under RTL', () {
      expect(AppFormat.money(const Money.pounds(-1300)), '\u200E-1,300');
      expect(AppFormat.money(const Money(-50)), '\u200E-0.50');
    });
  });

  group('isolate', () {
    test('wraps user text in first-strong isolates', () {
      expect(
        AppFormat.isolate('Castrol GTX 20W-50'),
        '\u2068Castrol GTX 20W-50\u2069',
      );
    });
  });

  test('dayMonth gives the day and month name', () {
    expect(AppFormat.dayMonth(DateTime(2026, 9, 10), 'ar'), '10 سبتمبر');
    expect(AppFormat.dayMonth(DateTime(2026, 9, 10), 'en'), '10 September');
  });

  test('month gives the month name alone', () {
    expect(AppFormat.month(DateTime(2027, 3, 25), 'ar'), 'مارس');
    expect(AppFormat.month(DateTime(2027, 3, 25), 'en'), 'March');
  });

  test('dayMonthYear adds the year, with no weekday and no comma', () {
    final sale = DateTime(2026, 9, 12, 10);

    expect(AppFormat.dayMonthYear(sale, 'ar'), '12 سبتمبر 2026');
    expect(AppFormat.dayMonthYear(sale, 'en'), '12 September 2026');
    expect(AppFormat.dayMonthYear(sale, 'fr'), '12 سبتمبر 2026');
  });

  test(
    'dayMonthFrom adds the year only when it is not the year it counts from',
    () {
      final from = DateTime(2026, 12, 14, 9);

      expect(
        AppFormat.dayMonthFrom(DateTime(2026, 12, 30), 'ar', from: from),
        '30 ديسمبر',
      );
      expect(
        AppFormat.dayMonthFrom(DateTime(2027, 12, 14), 'ar', from: from),
        '14 ديسمبر 2027',
      );
      expect(
        AppFormat.dayMonthFrom(DateTime(2027, 6, 14), 'en', from: from),
        '14 June 2027',
      );
    },
  );

  test('monthYear gives the month name and the year', () {
    final day = DateTime(2026, 8, 14);

    expect(AppFormat.monthYear(day, 'ar'), 'أغسطس 2026');
    expect(AppFormat.monthYear(day, 'en'), 'August 2026');
    expect(AppFormat.monthYear(day, 'fr'), 'أغسطس 2026');
  });

  group('time', () {
    final afternoon = DateTime(2026, 9, 25, 15, 40);
    final morning = DateTime(2026, 9, 25, 11, 10);

    test('Arabic marks ص and م with Latin digits', () {
      expect(AppFormat.time(afternoon, 'ar'), '3:40 م');
      expect(AppFormat.time(morning, 'ar'), '11:10 ص');
    });

    test('English marks AM and PM', () {
      expect(AppFormat.time(afternoon, 'en'), '3:40 PM');
      expect(AppFormat.time(morning, 'en'), '11:10 AM');
    });

    test('midnight and noon read as 12', () {
      expect(AppFormat.time(DateTime(2026, 9, 25), 'ar'), '12:00 ص');
      expect(AppFormat.time(DateTime(2026, 9, 25, 12, 5), 'en'), '12:05 PM');
    });

    test('an unsupported language code falls back to Arabic', () {
      expect(AppFormat.time(afternoon, 'fr'), AppFormat.time(afternoon, 'ar'));
    });
  });

  test('numericDate gives a zero-padded day, month and year', () {
    expect(AppFormat.numericDate(DateTime(2026, 9, 25, 15, 40)), '25/09/2026');
    expect(AppFormat.numericDate(DateTime(2026, 1, 5)), '05/01/2026');
  });

  test('fileMonth names the month in Arabic with a Latin year', () {
    expect(AppFormat.fileMonth(DateTime(2026, 9, 25, 15, 40)), 'سبتمبر_2026');
    expect(AppFormat.fileMonth(DateTime(2027, 1, 1)), 'يناير_2027');
  });

  test('fileDate joins a zero-padded day, month and year with hyphens', () {
    expect(AppFormat.fileDate(DateTime(2026, 9, 5, 23, 59)), '05-09-2026');
    expect(AppFormat.fileDate(DateTime(2026, 12, 31)), '31-12-2026');
  });

  test('fileStamp writes the moment in UTC, whatever the zone', () {
    final moment = DateTime.utc(2026, 10, 10, 9, 14);

    expect(AppFormat.fileStamp(moment), '2026-10-10_09-14-00');
    expect(AppFormat.fileStamp(moment.toLocal()), '2026-10-10_09-14-00');
  });

  test('Arabic dates keep Latin digits under symbols with Arabic-Indic '
      'ones, as Flutter 3.47 loads', () async {
    await GlobalMaterialLocalizations.delegate.load(const Locale('ar'));
    initializeDateFormattingCustom(
      locale: 'ar',
      symbols: DateSymbols.deserializeFromMap(
        dateTimeSymbolMap()['ar']!.serializeToMap()..['ZERODIGIT'] = '٠',
      ),
      patterns: dateTimePatternMap()['ar'],
    );
    final moment = DateTime(2026, 9, 25, 14, 5);

    for (final text in [
      AppFormat.date(moment, 'ar'),
      AppFormat.dayMonth(moment, 'ar'),
      AppFormat.dayMonthYear(moment, 'ar'),
      AppFormat.monthYear(moment, 'ar'),
      AppFormat.time(moment, 'ar'),
      AppFormat.fileMonth(moment),
    ]) {
      expect(RegExp(r'[٠-٩]').hasMatch(text), isFalse, reason: text);
    }
  });
}
