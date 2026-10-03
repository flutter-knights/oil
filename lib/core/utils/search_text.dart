import 'digits_input_formatter.dart';

abstract final class SearchText {
  static final _marks = RegExp(r'[\p{Mn}ـ]', unicode: true);
  static final _alef = RegExp('[آأإٱ]');

  static String fold(String input) =>
      DigitsInputFormatter.normalizeDigits(input)
          .toLowerCase()
          .replaceAll(_marks, '')
          .replaceAll(_alef, 'ا')
          .replaceAll('ة', 'ه')
          .replaceAll('ى', 'ي');
}
