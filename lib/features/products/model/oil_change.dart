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
  bool usedOil,
});

typedef OilVisit = ({String brand, String grade, int ml});

enum OilKind { engine, gearbox }

const _minVisitMl = 2000;
const _minGearVisitMl = 1000;
const _minGearGrade = 70;
const _maxGearGrade = 250;

final _gearWord = RegExp(
  'gear|atf|dexron|cvt|transmission|transmax|transaxle|differential|'
  'ناقل|جير|فتيس|ديفرنس|ترانس',
);
final _otherFluid = RegExp(
  'hydraulic|grease|brake|coolant|antifreeze|radiator|steering|'
  'iso|vg|compressor|industrial|'
  'هيدروليك|شحم|فرامل|ردياتير|رادياتير|انتيفريز|تجمد|تبريد|كولانت|'
  'باور|دركسيون|دريكسيون|كمبروسر|كومبروسر|كمبريسور|ضاغط|صناعي',
);
final _winter = RegExp(r'(?<!\d)(\d{1,2})\s*w');
final _number = RegExp(r'(?<!\d)\d{2,3}(?!\d)');

String _plain(String value) =>
    DigitsInputFormatter.normalizeDigits(value).toLowerCase();

String _folded(OilLine line) =>
    SearchText.fold('${line.brand} ${line.grade} ${line.name ?? ''}');

bool _isGearGrade(String grade) {
  final plain = _plain(grade);
  if (_winter.firstMatch(plain) case final winter?) {
    return int.parse(winter.group(1)!) >= _minGearGrade;
  }
  return _number.allMatches(plain).any((m) {
    final number = int.parse(m.group(0)!);
    return number >= _minGearGrade && number <= _maxGearGrade;
  });
}

bool isGearOil(OilLine line) {
  if (line.usedOil || line.sizeMl == pieceSizeMl) return false;
  if (line.grade.trim().isEmpty && (line.name ?? '').trim().isEmpty) {
    return false;
  }
  final folded = _folded(line);
  return !_otherFluid.hasMatch(folded) &&
      (_gearWord.hasMatch(folded) || _isGearGrade(line.grade));
}

bool isEngineOil(OilLine line) {
  if (line.usedOil || line.grade.trim().isEmpty || line.sizeMl == pieceSizeMl) {
    return false;
  }
  final folded = _folded(line);
  return !_gearWord.hasMatch(folded) &&
      !_otherFluid.hasMatch(folded) &&
      !_isGearGrade(line.grade);
}

int _ml(OilLine line) => line.byLiter ? line.qty : line.qty * line.sizeMl;

OilVisit? visitOf(Iterable<OilLine> lines, {OilKind kind = OilKind.engine}) {
  final (matches, minMl) = switch (kind) {
    OilKind.engine => (isEngineOil, _minVisitMl),
    OilKind.gearbox => (isGearOil, _minGearVisitMl),
  };
  final oils = [
    for (final line in lines)
      if (matches(line)) line,
  ];
  final ml = oils.fold(0, (sum, line) => sum + _ml(line));
  if (ml < minMl) return null;
  final main = oils.reduce((a, b) => _ml(b) > _ml(a) ? b : a);
  return (brand: main.brand, grade: main.grade, ml: ml);
}

Map<OilKind, OilVisit> visitsOf(Iterable<OilLine> lines) => {
  for (final kind in OilKind.values) kind: ?visitOf(lines, kind: kind),
};

int intervalMonths(String grade, {OilKind kind = OilKind.engine}) {
  if (kind == OilKind.gearbox) return 12;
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
