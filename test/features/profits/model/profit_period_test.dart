import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/profits/model/profit_period.dart';

void main() {
  test('the segments run day, week, month', () {
    expect(ProfitPeriod.values, [
      ProfitPeriod.day,
      ProfitPeriod.week,
      ProfitPeriod.month,
    ]);
  });

  test('a week opens on Saturday and closes on Friday', () {
    for (var day = 19; day <= 25; day++) {
      expect(
        ProfitPeriod.week.startOf(DateTime(2026, 9, day, 15, 40)),
        DateTime(2026, 9, 19),
      );
    }
    expect(
      ProfitPeriod.week.startOf(DateTime(2026, 9, 26)),
      DateTime(2026, 9, 26),
    );
  });

  test('a week reaches back across a month and a year', () {
    expect(
      ProfitPeriod.week.startOf(DateTime(2026, 10, 1, 9)),
      DateTime(2026, 9, 26),
    );
    expect(
      ProfitPeriod.week.startOf(DateTime(2027, 1, 1, 9)),
      DateTime(2026, 12, 26),
    );
  });

  test('a day and a month drop the time', () {
    final late = DateTime(2026, 9, 25, 23, 59, 59);
    expect(ProfitPeriod.day.startOf(late), DateTime(2026, 9, 25));
    expect(ProfitPeriod.month.startOf(late), DateTime(2026, 9));
  });

  test('shift steps by the constructor across month and year ends', () {
    expect(
      ProfitPeriod.day.shift(DateTime(2026, 9, 30), 1),
      DateTime(2026, 10, 1),
    );
    expect(
      ProfitPeriod.day.shift(DateTime(2026, 10, 1), -1),
      DateTime(2026, 9, 30),
    );
    expect(
      ProfitPeriod.week.shift(DateTime(2026, 9, 26), 1),
      DateTime(2026, 10, 3),
    );
    expect(
      ProfitPeriod.week.shift(DateTime(2026, 9, 26), -1),
      DateTime(2026, 9, 19),
    );
    expect(
      ProfitPeriod.week.shift(DateTime(2026, 12, 26), 1),
      DateTime(2027, 1, 2),
    );
    expect(
      ProfitPeriod.week.shift(DateTime(2027, 1, 2), -1),
      DateTime(2026, 12, 26),
    );
    expect(ProfitPeriod.month.shift(DateTime(2026, 12), 1), DateTime(2027));
    expect(ProfitPeriod.month.shift(DateTime(2027), -1), DateTime(2026, 12));
  });

  test('Egypt\'s clock changes never move a boundary', () {
    expect(
      ProfitPeriod.week.shift(DateTime(2026, 10, 24), 1),
      DateTime(2026, 10, 31),
    );
    expect(
      ProfitPeriod.week.startOf(DateTime(2026, 10, 30, 23, 30)),
      DateTime(2026, 10, 24),
    );
    expect(
      ProfitPeriod.day.shift(DateTime(2027, 4, 29), 1),
      DateTime(2027, 4, 30),
    );
  });
}
