import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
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
}
