final _unprintable = RegExp('[\u2068\u2069\u064B-\u0652]');
final _isolatedYeh = RegExp(
  '(?<=^|[^\u0621-\u064A]|[ءاأإآدذرزوؤة])\u064A(?![\u0622-\u064A])',
);

String pdfText(String text) =>
    text.replaceAll(_unprintable, '').replaceAll(_isolatedYeh, '\u0649');
