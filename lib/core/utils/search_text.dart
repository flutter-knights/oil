import 'digits_input_formatter.dart';

abstract final class SearchText {
  static final _ignored = RegExp(r'[\p{Mn}\p{Pd}\sـ]', unicode: true);
  static final _alef = RegExp('[آأإٱ]');
  static final _yaa = RegExp('[ىئ]');

  static String fold(String input) =>
      DigitsInputFormatter.normalizeDigits(input)
          .toLowerCase()
          .replaceAll(_ignored, '')
          .replaceAll(_alef, 'ا')
          .replaceAll(_yaa, 'ي')
          .replaceAll('ؤ', 'و')
          .replaceAll('ة', 'ه');
}
