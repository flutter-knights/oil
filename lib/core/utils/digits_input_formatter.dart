import 'package:flutter/services.dart';

class DigitsInputFormatter extends TextInputFormatter {
  final bool decimal;
  final int maxDecimals;

  const DigitsInputFormatter({this.decimal = false, this.maxDecimals = 2});

  static final _separators = RegExp('[٬, ]');
  static final _integer = RegExp(r'^\d*$');

  static final asciiDigits = TextInputFormatter.withFunction(
    (_, value) => value.copyWith(text: normalizeDigits(value.text)),
  );

  static String normalizeDigits(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        buffer.writeCharCode(0x30 + rune - 0x0660);
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        buffer.writeCharCode(0x30 + rune - 0x06F0);
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  static int? wholeNumber(String text) => int.tryParse(
    normalizeDigits(text).replaceAll(_separators, '').trim(),
    radix: 10,
  );

  String _normalize(String input) {
    final digits = normalizeDigits(input).replaceAll(_separators, '');
    return decimal ? digits.replaceAll('٫', '.') : digits;
  }

  RegExp get _pattern =>
      decimal ? RegExp('^\\d*(\\.\\d{0,$maxDecimals})?\$') : _integer;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = _normalize(newValue.text);
    if (!_pattern.hasMatch(text)) return oldValue;
    final cursor = newValue.selection.isValid
        ? newValue.selection.end
        : newValue.text.length;
    final offset = _normalize(newValue.text.substring(0, cursor)).length;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
