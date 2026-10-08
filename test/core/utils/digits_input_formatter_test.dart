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
  });
}
