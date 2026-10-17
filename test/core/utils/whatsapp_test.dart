import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/whatsapp.dart';

void main() {
  group('whatsappNumber', () {
    for (final typed in [
      '01012345678',
      '010 1234 5678',
      '010-1234-5678',
      '(010) 1234.5678',
      '+201012345678',
      '+20 101 234 5678',
      '00201012345678',
    ]) {
      test('«$typed» is 201012345678', () {
        expect(whatsappNumber(typed), '201012345678');
      });
    }

    test('another country keeps its code, with or without 00', () {
      expect(whatsappNumber('+966501234567'), '966501234567');
      expect(whatsappNumber('00966501234567'), '966501234567');
    });

    test(
      'a landline, a short mobile or a number missing its 0 passes through',
      () {
        expect(whatsappNumber('0223456789'), '0223456789');
        expect(whatsappNumber('02234567890'), '02234567890');
        expect(whatsappNumber('0101234567'), '0101234567');
        expect(whatsappNumber('1012345678'), '1012345678');
      },
    );

    for (final typed in [null, '', '-', '+', '00']) {
      test('«$typed» has no number', () {
        expect(whatsappNumber(typed), isNull);
      });
    }
  });

  group('whatsappUri', () {
    test('opens the number on wa.me with the message percent-encoded', () {
      const message = 'أهلاً يا علي\nشكرًا';
      final uri = whatsappUri('201012345678', message);
      final raw = uri.toString();

      expect(raw, startsWith('https://wa.me/201012345678?text='));
      expect(raw, contains('%20'));
      expect(raw, contains('%0A'));
      expect(raw, isNot(contains('+')));
      expect((uri.host, uri.path), ('wa.me', '/201012345678'));
      expect(uri.queryParameters['text'], message);
    });

    test('a text holding URL characters arrives whole', () {
      const message = 'زيت & فلتر #1 + 50% ?=';
      final uri = whatsappUri('20100', message);

      expect(uri.queryParameters['text'], message);
      expect(
        RegExp('[&#+?=]').hasMatch(uri.toString().split('?text=').last),
        isFalse,
      );
    });
  });
}
