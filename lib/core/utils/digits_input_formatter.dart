import 'package:flutter/services.dart';

class DigitsInputFormatter extends TextInputFormatter {
  final bool decimal;
  final int maxDecimals;
  final bool group;

  const DigitsInputFormatter({
    this.decimal = false,
    this.maxDecimals = 2,
    this.group = false,
  }) : assert(!decimal || !group);

  static final _separators = RegExp('[٬, ]');
  static final _integer = RegExp(r'^\d*$');
  static final _thousands = RegExp(r'\B(?=(\d{3})+(?!\d))');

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

  static const _limit = 1000000000;

  static int? wholeNumber(String text) {
    final number = int.tryParse(
      normalizeDigits(text).replaceAll(_separators, '').trim(),
      radix: 10,
    );
    return number == null || number >= _limit ? null : number;
  }

  static int? millilitres(String text) {
    final litres = double.tryParse(normalizeDigits(text).replaceAll('٫', '.'));
    return litres == null || litres >= _limit ? null : (litres * 1000).round();
  }

  static String grouped(String text) {
    final digits = normalizeDigits(text).replaceAll(_separators, '');
    return _integer.hasMatch(digits)
        ? digits.replaceAll(_thousands, ',')
        : text;
  }

  static int _offsetAfter(String text, int digits) {
    var offset = 0;
    for (var seen = 0; seen < digits; offset++) {
      if (text[offset] != ',') seen++;
    }
    return offset;
  }

  String _normalize(String input) {
    final digits = normalizeDigits(input).replaceAll(_separators, '');
    return decimal ? digits.replaceAll('٫', '.') : digits;
  }

  RegExp get _pattern =>
      decimal ? RegExp('^\\d*(\\.\\d{0,$maxDecimals})?\$') : _integer;

  TextEditingValue _deleteThroughSeparator(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final cursor = newValue.selection.end;
    final backspacedSeparator =
        cursor > 0 &&
        oldValue.selection.isCollapsed &&
        oldValue.selection.end == cursor + 1 &&
        newValue.text.length == oldValue.text.length - 1 &&
        _normalize(newValue.text) == _normalize(oldValue.text);
    if (!backspacedSeparator) return newValue;
    return TextEditingValue(
      text: newValue.text.replaceRange(cursor - 1, cursor, ''),
      selection: TextSelection.collapsed(offset: cursor - 1),
    );
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final edit = group ? _deleteThroughSeparator(oldValue, newValue) : newValue;
    final text = _normalize(edit.text);
    if (!_pattern.hasMatch(text)) return oldValue;
    final cursor = edit.selection.isValid
        ? edit.selection.end
        : edit.text.length;
    final digits = _normalize(edit.text.substring(0, cursor)).length;
    if (!group) {
      return TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: digits),
      );
    }
    final shown = text.replaceAll(_thousands, ',');
    return TextEditingValue(
      text: shown,
      selection: TextSelection.collapsed(offset: _offsetAfter(shown, digits)),
    );
  }
}
