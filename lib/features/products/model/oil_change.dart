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

typedef OilVisit = ({String grade, int ml});

typedef OilEstimate = ({DateTime due, bool ownGap});

enum OilStatus { upcoming, soon, due, late, stale }

const minVisitMl = 3000;
const maxVisitMl = 12000;
const tradeContainerMl = 10000;
const soonDays = 14;
const staleDays = 90;
const minRhythmDays = 21;
const minGapDays = 60;
const maxGapDays = 240;
const gapsKept = 3;

final _notEngine = RegExp(
  'gear|atf|dexron|hydraulic|grease|brake|coolant|differential|cvt|'
  'ناقل|جير|فتيس|هيدروليك|شحم|فرامل|ردياتير|ديفرنس',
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
  return (grade: main.grade, ml: ml);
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

DateTime _day(DateTime date) => DateTime.utc(date.year, date.month, date.day);

int? _ownGapDays(Iterable<DateTime> visits) {
  final days = ({for (final visit in visits) _day(visit)}.toList()..sort());
  final gaps = [
    for (var i = 1; i < days.length; i++)
      days[i].difference(days[i - 1]).inDays,
  ].where((gap) => gap >= minRhythmDays).toList();
  if (gaps.isEmpty) return null;
  final recent = gaps.sublist(max(0, gaps.length - gapsKept))..sort();
  final middle = recent.length ~/ 2;
  final median = recent.length.isOdd
      ? recent[middle]
      : ((recent[middle - 1] + recent[middle]) / 2).round();
  return median.clamp(minGapDays, maxGapDays);
}

OilEstimate nextChange({
  required DateTime last,
  required String grade,
  List<DateTime> earlier = const [],
  DateTime? from,
}) {
  final anchor = from ?? last;
  final days = _ownGapDays([...earlier, last]);
  if (days == null) {
    return (due: addMonths(anchor, intervalMonths(grade)), ownGap: false);
  }
  return (
    due: DateTime(
      anchor.year,
      anchor.month,
      anchor.day + days,
      anchor.hour,
      anchor.minute,
    ),
    ownGap: true,
  );
}

int daysUntil(DateTime date, DateTime today) =>
    _day(date).difference(_day(today)).inDays;

OilStatus statusOn(DateTime due, DateTime today) {
  final days = daysUntil(due, today);
  if (days > soonDays) return OilStatus.upcoming;
  if (days > 0) return OilStatus.soon;
  if (days == 0) return OilStatus.due;
  return days >= -staleDays ? OilStatus.late : OilStatus.stale;
}
