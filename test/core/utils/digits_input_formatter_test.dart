import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/digits_input_formatter.dart';

TextEditingValue _type(
  DigitsInputFormatter formatter,
  String text, {
  int? cursor,
  String before = '',
}) {
  return formatter.formatEditUpdate(
    TextEditingValue(text: before),
    TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor ?? text.length),
    ),
  );
}

TextEditingValue _caret(String text) => TextEditingValue(
  text: text.replaceFirst('|', ''),
  selection: TextSelection.collapsed(offset: text.indexOf('|')),
);

String _marked(TextEditingValue value) => value.text.replaceRange(
  value.selection.baseOffset,
  value.selection.baseOffset,
  '|',
);

void main() {
  const integer = DigitsInputFormatter();
  const decimal = DigitsInputFormatter(decimal: true);

  test('Arabic-Indic and Persian digits become ASCII', () {
    expect(_type(integer, '١٢٣').text, '123');
    expect(_type(integer, '۱۲').text, '12');
  });

  test('the Arabic thousands separator and spaces are dropped', () {
    expect(_type(integer, '١٬٥٠٠').text, '1500');
    expect(_type(integer, '1 500').text, '1500');
  });

  test('the Arabic decimal separator means a decimal point', () {
    expect(_type(decimal, '١٫٥').text, '1.5');
  });

  test('a comma groups thousands, the way AppFormat shows amounts', () {
    expect(_type(decimal, '1,300').text, '1300');
    expect(_type(integer, '12,400').text, '12400');
  });

  test('an edit that is not a number is rejected', () {
    expect(_type(integer, '12a', before: '12').text, '12');
    expect(_type(integer, '1.5', before: '1').text, '1');
    expect(_type(decimal, '1.555', before: '1.55').text, '1.55');
  });

  test('the caret stays where the user typed', () {
    final value = _type(integer, '1٬2٣4', cursor: 3);
    expect(value.text, '1234');
    expect(value.selection.baseOffset, 2);
  });

  test('normalizeDigits keeps everything but digits as typed', () {
    expect(DigitsInputFormatter.normalizeDigits('فاتورة ١٠٤٢'), 'فاتورة 1042');
  });

  group('wholeNumber', () {
    test('reads a typed whole number with its separators and digits', () {
      expect(DigitsInputFormatter.wholeNumber('1,000'), 1000);
      expect(DigitsInputFormatter.wholeNumber('١٬٥٠٠'), 1500);
      expect(DigitsInputFormatter.wholeNumber(' 1 500 '), 1500);
      expect(DigitsInputFormatter.wholeNumber('0'), 0);
    });

    test('is null for empty or non-whole text', () {
      expect(DigitsInputFormatter.wholeNumber(''), isNull);
      expect(DigitsInputFormatter.wholeNumber('   '), isNull);
      expect(DigitsInputFormatter.wholeNumber('1.5'), isNull);
      expect(DigitsInputFormatter.wholeNumber('12a'), isNull);
      expect(DigitsInputFormatter.wholeNumber('0x10'), isNull);
    });

    test('is null past nine digits, before piasters can overflow', () {
      expect(DigitsInputFormatter.wholeNumber('999,999,999'), 999999999);
      expect(DigitsInputFormatter.wholeNumber('1,000,000,000'), isNull);
      expect(DigitsInputFormatter.wholeNumber('99999999999999999'), isNull);
      expect(DigitsInputFormatter.wholeNumber('184467440737095517'), isNull);
    });
  });

  group('decimalNumber', () {
    test('reads a typed litre count', () {
      expect(DigitsInputFormatter.decimalNumber('4'), 4);
      expect(DigitsInputFormatter.decimalNumber('2.5'), 2.5);
      expect(DigitsInputFormatter.decimalNumber('0'), 0);
      expect(DigitsInputFormatter.decimalNumber(''), isNull);
    });

    test('is null past nine digits, before millilitres can overflow', () {
      expect(DigitsInputFormatter.decimalNumber('999999999.99'), 999999999.99);
      expect(DigitsInputFormatter.decimalNumber('1000000000'), isNull);
      expect(DigitsInputFormatter.decimalNumber('99999999999999999'), isNull);
    });
  });

  group('grouping', () {
    const grouping = DigitsInputFormatter(group: true);

    String edit(String before, String after) =>
        _marked(grouping.formatEditUpdate(_caret(before), _caret(after)));

    test('typing groups thousands with the caret at the end', () {
      expect(edit('|', '1|'), '1|');
      expect(edit('123|', '1234|'), '1,234|');
      expect(edit('1,234|', '1,2345|'), '12,345|');
      expect(edit('123,456|', '123,4567|'), '1,234,567|');
    });

    test('a digit typed in the middle keeps the caret after it', () {
      expect(edit('1,2|34', '1,29|34'), '12,9|34');
      expect(edit('12,|345', '12,9|345'), '129|,345');
    });

    test('a paste is grouped as a whole', () {
      expect(edit('|', '1234567|'), '1,234,567|');
      expect(edit('|', '١٬٥٠٠|'), '1,500|');
      expect(edit('|', '12,400|'), '12,400|');
      expect(edit('|', '1 500|'), '1,500|');
      expect(edit('1|,000', '123|,000'), '123|,000');
    });

    test('pasting the same digits over a selection deletes nothing', () {
      final value = grouping.formatEditUpdate(
        const TextEditingValue(
          text: '1,234',
          selection: TextSelection(baseOffset: 0, extentOffset: 5),
        ),
        _caret('1234|'),
      );

      expect(_marked(value), '1,234|');
    });

    test('deleting a digit regroups and keeps the caret in place', () {
      expect(edit('12|,345', '1|,345'), '1|,345');
      expect(edit('1|,234', '|,234'), '|234');
      expect(edit('1,2|34', '1,|34'), '1|34');
    });

    test('backspace on a comma deletes the digit before it', () {
      expect(edit('1,|234', '1|234'), '|234');
      expect(edit('12,|345', '12|345'), '1|,345');
      expect(edit('1,234,|567', '1,234|567'), '123|,567');
    });

    test('anything but a whole number is rejected', () {
      expect(edit('1,234|', '1,234.|'), '1,234|');
      expect(edit('12|', '12a|'), '12|');
    });

    test('grouped writes a value the way the field shows it', () {
      expect(DigitsInputFormatter.grouped('1250'), '1,250');
      expect(DigitsInputFormatter.grouped('1,250'), '1,250');
      expect(DigitsInputFormatter.grouped('١٢٥٠٠٠٠'), '1,250,000');
      expect(DigitsInputFormatter.grouped('950'), '950');
      expect(DigitsInputFormatter.grouped(''), '');
      expect(DigitsInputFormatter.grouped('9.5'), '9.5');
      expect(
        DigitsInputFormatter.wholeNumber(
          DigitsInputFormatter.grouped('1234567'),
        ),
        1234567,
      );
    });
  });
}
