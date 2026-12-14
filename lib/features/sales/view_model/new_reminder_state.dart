import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../products/model/oil_change.dart';
import '../model/customer.dart';
import '../model/reminder.dart';

enum NewReminderField { customerName, phone, plate }

enum NewReminderStatus {
  loading,
  loadFailed,
  editing,
  inProgress,
  saved,
  failed,
}

final class NewReminderState extends Equatable {
  final List<Customer> customers;
  final int? presetId;
  final Map<NewReminderField, String> input;
  final OilKind kind;
  final DateTime changedOn;
  final ReminderPick pick;
  final Map<NewReminderField, FieldError> errors;
  final bool phoneFromMatch;
  final NewReminderStatus status;
  final Failure? failure;

  const NewReminderState({
    this.customers = const [],
    this.presetId,
    this.input = const {},
    this.kind = OilKind.engine,
    required this.changedOn,
    this.pick = const ReminderPick(on: true),
    this.errors = const {},
    this.phoneFromMatch = false,
    this.status = NewReminderStatus.loading,
    this.failure,
  });

  String text(NewReminderField field) => (input[field] ?? '').trim();

  Customer? get preset =>
      customers.where((customer) => customer.id == presetId).firstOrNull;

  Customer? get match {
    final name = text(NewReminderField.customerName);
    final preset = this.preset;
    if (preset != null && preset.name.trim() == name) return preset;
    return customers.named(name);
  }

  ReminderSpan? get activeSpan => pick.activeSpan('', kind: kind);

  DateTime? get remindOn => pick.remindOn(changedOn, '', kind: kind);

  bool get isBusy =>
      status == NewReminderStatus.inProgress ||
      status == NewReminderStatus.saved;

  NewReminderState copyWith({
    List<Customer>? customers,
    int? presetId,
    Map<NewReminderField, String>? input,
    OilKind? kind,
    DateTime? changedOn,
    ReminderPick? pick,
    Map<NewReminderField, FieldError>? errors,
    bool? phoneFromMatch,
    NewReminderStatus? status,
    Failure? Function()? failure,
  }) {
    return NewReminderState(
      customers: customers ?? this.customers,
      presetId: presetId ?? this.presetId,
      input: input ?? this.input,
      kind: kind ?? this.kind,
      changedOn: changedOn ?? this.changedOn,
      pick: pick ?? this.pick,
      errors: errors ?? this.errors,
      phoneFromMatch: phoneFromMatch ?? this.phoneFromMatch,
      status: status ?? this.status,
      failure: failure == null ? this.failure : failure(),
    );
  }

  @override
  List<Object?> get props => [
    customers,
    presetId,
    input,
    kind,
    changedOn,
    pick,
    errors,
    phoneFromMatch,
    status,
    failure,
  ];
}
