import 'package:equatable/equatable.dart';

class ReminderEntry extends Equatable {
  final DateTime visitAt;
  final int count;
  final DateTime? openedAt;
  final DateTime? snoozeUntil;
  final bool stopped;
  final DateTime? clockFrom;

  const ReminderEntry({
    required this.visitAt,
    this.count = 0,
    this.openedAt,
    this.snoozeUntil,
    this.stopped = false,
    this.clockFrom,
  });

  ReminderEntry copyWith({
    int? count,
    DateTime? openedAt,
    DateTime? snoozeUntil,
    bool? stopped,
    DateTime? clockFrom,
  }) => ReminderEntry(
    visitAt: visitAt,
    count: count ?? this.count,
    openedAt: openedAt ?? this.openedAt,
    snoozeUntil: snoozeUntil ?? this.snoozeUntil,
    stopped: stopped ?? this.stopped,
    clockFrom: clockFrom ?? this.clockFrom,
  );

  Map<String, dynamic> toJson() => {
    'visitAt': visitAt.toIso8601String(),
    'count': count,
    'openedAt': openedAt?.toIso8601String(),
    'snoozeUntil': snoozeUntil?.toIso8601String(),
    'stopped': stopped,
    'clockFrom': clockFrom?.toIso8601String(),
  };

  static ReminderEntry? fromJson(Object? json) {
    if (json is! Map) return null;
    final visitAt = _date(json['visitAt']);
    if (visitAt == null) return null;
    final count = json['count'];
    return ReminderEntry(
      visitAt: visitAt,
      count: count is int && count >= 0 ? count : 0,
      openedAt: _date(json['openedAt']),
      snoozeUntil: _date(json['snoozeUntil']),
      stopped: json['stopped'] == true,
      clockFrom: _date(json['clockFrom']),
    );
  }

  static DateTime? _date(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;

  @override
  List<Object?> get props => [
    visitAt,
    count,
    openedAt,
    snoozeUntil,
    stopped,
    clockFrom,
  ];
}
