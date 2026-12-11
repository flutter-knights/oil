import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/settings/model/message_settings.dart';

void main() {
  group('MessageSettings', () {
    test('starts with the line on for both kinds of invoice', () {
      const settings = MessageSettings();

      expect(settings.showsFor(isDebt: false), isTrue);
      expect(settings.showsFor(isDebt: true), isTrue);
      expect(settings.balanceLine, isNull);
    });

    test('each kind of invoice has its own switch', () {
      const settings = MessageSettings(onCash: false);

      expect(settings.showsFor(isDebt: false), isFalse);
      expect(settings.showsFor(isDebt: true), isTrue);
    });

    test('a line needs text and the amount tag', () {
      expect(MessageSettings.lineError('  '), BalanceLineError.empty);
      expect(
        MessageSettings.lineError('حسابك لحد النهارده'),
        BalanceLineError.missingAmount,
      );
      expect(MessageSettings.lineError('حسابك {owed} ج.م'), isNull);
    });

    test('copyWith keeps what it is not given and can clear the line', () {
      const settings = MessageSettings(balanceLine: 'x {owed}', onDebt: false);

      expect(settings.copyWith(onCash: false).balanceLine, 'x {owed}');
      expect(settings.copyWith(onCash: false).onDebt, isFalse);
      expect(settings.copyWith(balanceLine: () => null).balanceLine, isNull);
    });

    test('round-trips through json', () {
      const settings = MessageSettings(
        onCash: false,
        balanceLine: 'حسابك {owed} ج.م',
      );

      expect(MessageSettings.fromJson(settings.toJson()), settings);
    });

    test('reads a broken json as the defaults', () {
      expect(
        MessageSettings.fromJson({
          'onCash': 'yes',
          'onDebt': null,
          'balanceLine': 'no tag',
        }),
        const MessageSettings(),
      );
    });
  });
}
