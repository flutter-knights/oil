DateTime dateOnly(DateTime clock) =>
    DateTime(clock.year, clock.month, clock.day);

DateTime atClockOn(DateTime day, DateTime clock) => DateTime(
  day.year,
  day.month,
  day.day,
  clock.hour,
  clock.minute,
  clock.second,
);
