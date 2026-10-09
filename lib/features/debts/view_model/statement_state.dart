import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../model/statement.dart';

sealed class StatementState extends Equatable {
  const StatementState();

  @override
  List<Object?> get props => const [];
}

final class StatementLoading extends StatementState {
  const StatementLoading();
}

final class StatementLoaded extends StatementState {
  final Statement statement;
  final DateTime today;

  const StatementLoaded({required this.statement, required this.today});

  @override
  List<Object?> get props => [statement, today];
}

final class StatementError extends StatementState {
  final Failure failure;

  const StatementError({required this.failure});

  @override
  List<Object?> get props => [failure];
}
