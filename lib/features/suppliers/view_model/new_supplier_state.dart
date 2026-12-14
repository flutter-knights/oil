import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';

enum NewSupplierField { name, phone, opening }

enum NewSupplierStatus { editing, inProgress, saved, failed }

final class NewSupplierState extends Equatable {
  final List<String> names;
  final Map<NewSupplierField, String> input;
  final DateTime owedSince;
  final Map<NewSupplierField, FieldError> errors;
  final NewSupplierStatus status;
  final Failure? failure;
  final int? savedId;

  const NewSupplierState({
    this.names = const [],
    this.input = const {},
    required this.owedSince,
    this.errors = const {},
    this.status = NewSupplierStatus.editing,
    this.failure,
    this.savedId,
  });

  String text(NewSupplierField field) => (input[field] ?? '').trim();

  bool get isBusy =>
      status == NewSupplierStatus.inProgress ||
      status == NewSupplierStatus.saved;

  NewSupplierState copyWith({
    List<String>? names,
    Map<NewSupplierField, String>? input,
    DateTime? owedSince,
    Map<NewSupplierField, FieldError>? errors,
    NewSupplierStatus? status,
    Failure? Function()? failure,
    int? savedId,
  }) {
    return NewSupplierState(
      names: names ?? this.names,
      input: input ?? this.input,
      owedSince: owedSince ?? this.owedSince,
      errors: errors ?? this.errors,
      status: status ?? this.status,
      failure: failure == null ? this.failure : failure(),
      savedId: savedId ?? this.savedId,
    );
  }

  @override
  List<Object?> get props => [
    names,
    input,
    owedSince,
    errors,
    status,
    failure,
    savedId,
  ];
}
