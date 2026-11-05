import 'digits_input_formatter.dart';

final _nonDigits = RegExp(r'\D');

String? contactPhone(String raw) {
  final ascii = DigitsInputFormatter.normalizeDigits(raw);
  var digits = ascii.replaceAll(_nonDigits, '');
  if (digits.isEmpty) return null;
  if (raw.contains('+')) digits = '00$digits';
  if (digits.startsWith('0020')) {
    final national = digits.substring(4);
    return national.startsWith('0') ? national : '0$national';
  }
  if (digits.startsWith('20') && digits.length >= 11 && digits.length <= 12) {
    return '0${digits.substring(2)}';
  }
  return digits;
}
