import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/features/sales/view/invoice/pdf_text.dart';

const _yeh = '\u064A';
const _alefMaksura = '\u0649';

void main() {
  group('a «ي» the shaper would isolate becomes «ى»', () {
    test('after each letter that does not join the next one', () {
      for (final letter in 'ءاأإآدذرزوؤة'.split('')) {
        expect(
          pdfText('ب$letter$_yeh'),
          'ب$letter$_alefMaksura',
          reason: letter,
        );
      }
    });

    test('before «،», on its own and before Latin or digits', () {
      expect(pdfText('هادي، علي'), 'هاد$_alefMaksura، علي');
      expect(pdfText('ي'), _alefMaksura);
      expect(pdfText('ي ب'), '$_alefMaksura ب');
      expect(pdfText('زي5'), 'ز${_alefMaksura}5');
    });

    test('so the shop and its customers print whole', () {
      expect(pdfText('محل الجنزوري للزيوت'), 'محل الجنزور$_alefMaksura للزيوت');
      expect(pdfText('مجدي'), 'مجد$_alefMaksura');
    });
  });

  test('a «ي» that joins a neighbour is untouched', () {
    for (final word in [
      'علي',
      'الباقي',
      'سايب',
      'الإجمالي',
      'محمد فتحي',
      'رين',
      'يي',
      '\u0640\u064A',
      '\u0649\u064A',
    ]) {
      expect(pdfText(word), word, reason: word);
    }
  });

  test('drops every Arabic mark before it looks at the neighbours', () {
    expect(pdfText('شكرًا لتعاملكم معنا'), 'شكرا لتعاملكم معنا');
    expect(pdfText('ب\u064B\u064C\u064D\u064E\u064F\u0650\u0651\u0652'), 'ب');
    expect(pdfText('مجد\u0650ي'), 'مجد$_alefMaksura');
    expect(pdfText('عل\u0650ي\u0651'), 'علي');
  });

  test('drops the isolation marks before it looks at the neighbours', () {
    expect(pdfText(AppFormat.isolate('Mobil 5W-30')), 'Mobil 5W-30');
    expect(pdfText('عل\u2069ي'), 'علي');
    expect(pdfText(AppFormat.isolate('مجدي')), 'مجد$_alefMaksura');
  });

  test(
    'is idempotent, so a piece already ready for the PDF passes unchanged',
    () {
      for (final text in [
        'محل الجنزوري للزيوت',
        'هادي، علي',
        'شكرًا',
        'سايب',
      ]) {
        expect(pdfText(pdfText(text)), pdfText(text), reason: text);
      }
    },
  );

  test('leaves Latin, digits and punctuation alone', () {
    for (final text in [
      'Castrol GTX 20W-50',
      '3,090',
      '25/09/2026',
      'ن ص ق 7310',
      'ج.م',
      '—',
    ]) {
      expect(pdfText(text), text);
    }
  });
}
