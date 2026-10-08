import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../model/expense.dart';

enum ExpenseField { amount }

enum ExpenseStatus { editing, inProgress, saved, deleted, failed }

final class ExpenseState extends Equatable {
  final DateTime day;
  final Expense? expense;
  final String amount;
  final String title;
  final List<String> titles;
  final Map<ExpenseField, FieldError> errors;
  final ExpenseStatus status;
  final Failure? failure;

  const ExpenseState({
    required this.day,
    this.expense,
    this.amount = '',
    this.title = '',
    this.titles = const [],
    this.errors = const {},
    this.status = ExpenseStatus.editing,
    this.failure,
  });

  bool get isEditing => expense != null;

  bool get isBusy => switch (status) {
    ExpenseStatus.inProgress ||
    ExpenseStatus.saved ||
    ExpenseStatus.deleted => true,
    ExpenseStatus.editing || ExpenseStatus.failed => false,
  };

  ExpenseState copyWith({
    String? amount,
    String? title,
    List<String>? titles,
    Map<ExpenseField, FieldError>? errors,
    ExpenseStatus? status,
    Failure? Function()? failure,
  }) {
    return ExpenseState(
      day: day,
      expense: expense,
      amount: amount ?? this.amount,
      title: title ?? this.title,
      titles: titles ?? this.titles,
      errors: errors ?? this.errors,
      status: status ?? this.status,
      failure: failure == null ? this.failure : failure(),
    );
  }

  @override
  List<Object?> get props => [
    day,
    expense,
    amount,
    title,
    titles,
    errors,
    status,
    failure,
  ];
}
