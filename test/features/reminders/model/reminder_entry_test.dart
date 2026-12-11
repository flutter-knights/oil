import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/reminders/model/reminder_entry.dart';

void main() {
  final full = ReminderEntry(
    visitAt: DateTime(2026, 6, 12, 15, 30),
    count: 2,
    openedAt: DateTime(2026, 12, 9, 9, 5),
    snoozeUntil: DateTime(2026, 12, 26),
    stopped: true,
    clockFrom: DateTime(2026, 12, 12),
  );

  test('every field survives a trip through JSON text', () {
    final back = ReminderEntry.fromJson(jsonDecode(jsonEncode(full.toJson())));

    expect(back, full);
  });

  test('an entry with only a visit round-trips to the same entry', () {
    final bare = ReminderEntry(visitAt: DateTime(2026, 6, 12, 15));

    expect(ReminderEntry.fromJson(jsonDecode(jsonEncode(bare.toJson()))), bare);
  });

  test('copyWith changes one field and keeps the rest', () {
    final next = full.copyWith(count: 3);

    expect(next.count, 3);
    expect(next.visitAt, full.visitAt);
    expect(next.openedAt, full.openedAt);
    expect(next.stopped, isTrue);
  });

  test('anything that is not a map, or has no readable visit, is dropped', () {
    expect(ReminderEntry.fromJson(null), isNull);
    expect(ReminderEntry.fromJson('x'), isNull);
    expect(ReminderEntry.fromJson([1]), isNull);
    expect(ReminderEntry.fromJson(<String, dynamic>{}), isNull);
    expect(ReminderEntry.fromJson({'visitAt': 5}), isNull);
    expect(ReminderEntry.fromJson({'visitAt': 'not a date'}), isNull);
  });

  test('a bad count, flag or date falls back instead of failing', () {
    final entry = ReminderEntry.fromJson({
      'visitAt': '2026-06-12T15:00:00.000',
      'count': -4,
      'stopped': 'true',
      'openedAt': 'yesterday',
      'snoozeUntil': 7,
      'clockFrom': null,
      'extra': 'ignored',
    });

    expect(entry, ReminderEntry(visitAt: DateTime(2026, 6, 12, 15)));
  });
}
