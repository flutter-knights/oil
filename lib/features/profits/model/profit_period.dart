enum ProfitPeriod {
  day,
  week,
  month;

  DateTime startOf(DateTime value) => switch (this) {
    ProfitPeriod.day => DateTime(value.year, value.month, value.day),
    ProfitPeriod.week => DateTime(
      value.year,
      value.month,
      value.day - (value.weekday - DateTime.saturday) % 7,
    ),
    ProfitPeriod.month => DateTime(value.year, value.month),
  };

  DateTime shift(DateTime start, int steps) => switch (this) {
    ProfitPeriod.day => DateTime(start.year, start.month, start.day + steps),
    ProfitPeriod.week => DateTime(
      start.year,
      start.month,
      start.day + 7 * steps,
    ),
    ProfitPeriod.month => DateTime(start.year, start.month + steps),
  };
}
