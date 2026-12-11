import 'dart:math';

import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/search_text.dart';
import 'product.dart';

typedef OilLine = ({
  String brand,
  String grade,
  String? name,
  int sizeMl,
  bool byLiter,
  int qty,
});

typedef OilVisit = ({String brand, String grade, int ml});

const minVisitMl = 3000;
const maxVisitMl = 12000;
const tradeContainerMl = 10000;

final _notEngine = RegExp(
  'gear|atf|dexron|hydraulic|grease|brake|coolant|differential|cvt|'
  'antifreeze|radiator|transmission|transmax|transaxle|'
  'ناقل|جير|فتيس|هيدروليك|شحم|فرامل|ردياتير|رادياتير|ديفرنس|'
  'انتيفريز|تجمد|تبريد|كولانت|ترانس',
);
final _winter = RegExp(r'(?<!\d)(\d{1,2})\s*w');
final _hot = RegExp(r'(?:w|sae)[\s\p{Pd}]*(\d{2,3})', unicode: true);
const _gearViscosity = 70;

bool isEngineOil(OilLine line) {
  if (line.grade.trim().isEmpty || line.sizeMl == pieceSizeMl) return false;
  final label = '${line.brand} ${line.grade} ${line.name ?? ''}';
  if (_notEngine.hasMatch(SearchText.fold(label))) return false;
  final text = _plain(label);
  final numbers = [
    _winter.firstMatch(text)?.group(1),
    for (final match in _hot.allMatches(text)) match.group(1),
  ];
  return numbers.every(
    (number) => (int.tryParse(number ?? '') ?? 0) < _gearViscosity,
  );
}

String _plain(String value) =>
    DigitsInputFormatter.normalizeDigits(value).toLowerCase();

int _ml(OilLine line) => line.byLiter ? line.qty : line.qty * line.sizeMl;

OilVisit? visitOf(Iterable<OilLine> lines) {
  final engine = [
    for (final line in lines)
      if (isEngineOil(line) && (line.byLiter || line.sizeMl < tradeContainerMl))
        line,
  ];
  final ml = engine.fold(0, (sum, line) => sum + _ml(line));
  if (ml < minVisitMl || ml > maxVisitMl) return null;
  final main = engine.reduce((a, b) => _ml(b) > _ml(a) ? b : a);
  return (brand: main.brand, grade: main.grade, ml: ml);
}

int intervalMonths(String grade) {
  final winter = int.tryParse(
    _winter.firstMatch(_plain(grade))?.group(1) ?? '',
  );
  return switch (winter) {
    final w? when w <= 5 => 6,
    10 => 4,
    15 || 20 || 25 => 3,
    _ => 4,
  };
}

DateTime addMonths(DateTime date, int months) {
  final index = date.month - 1 + months;
  final year = date.year + (index / 12).floor();
  final month = index % 12 + 1;
  return DateTime(
    year,
    month,
    min(date.day, DateTime(year, month + 1, 0).day),
    date.hour,
    date.minute,
    date.second,
    date.millisecond,
    date.microsecond,
  );
}
