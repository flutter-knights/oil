import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/contact_phone.dart';
import 'package:oil/core/utils/whatsapp.dart';

void main() {
  group('contactPhone', () {
    for (final stored in [
      '01012345678',
      '0101 234 5678',
      '0101-234-5678',
      '(0101) 234.5678',
      '+201012345678',
      '+20 101 234 5678',
      '+20 (0)101 234 5678',
      '(+20) 101 234 5678',
      '201012345678',
      '20 101 234 5678',
      '00201012345678',
      '٠١٠١٢٣٤٥٦٧٨',
      '+٢٠ ١٠١ ٢٣٤ ٥٦٧٨',
      ' +20 101 234 5678 ',
    ]) {
      test('«$stored» becomes 01012345678', () {
        expect(contactPhone(stored), '01012345678');
        expect(whatsappNumber(contactPhone(stored)), '201012345678');
      });
    }

    test('a Cairo landline keeps its area code', () {
      expect(contactPhone('+20 2 2345 6789'), '0223456789');
      expect(contactPhone('02 2345 6789'), '0223456789');
      expect(contactPhone('20 2 2345 6789'), '0223456789');
    });

    test('a ten-digit number starting with 20 is not an Egyptian code', () {
      expect(contactPhone('201 555 1234'), '2015551234');
    });

    test('another country keeps its code behind 00', () {
      expect(contactPhone('+966 50 123 4567'), '00966501234567');
      expect(contactPhone('00966501234567'), '00966501234567');
      expect(whatsappNumber(contactPhone('+966 50 123 4567')), '966501234567');
    });

    test('nothing but separators is no number', () {
      expect(contactPhone(''), isNull);
      expect(contactPhone(' - () '), isNull);
      expect(contactPhone('+'), isNull);
    });
  });
}
