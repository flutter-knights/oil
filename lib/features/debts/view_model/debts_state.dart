import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/money.dart';
import '../model/statement.dart';

sealed class DebtsState extends Equatable {
  const DebtsState();

  @override
  List<Object?> get props => const [];
}

final class DebtsLoading extends DebtsState {
  const DebtsLoading();
}

final class DebtsLoaded extends DebtsState {
  final List<Statement> debtors;
  final List<Statement> matches;
  final String query;

  const DebtsLoaded({
    required this.debtors,
    required this.matches,
    this.query = '',
  });

  Money get total =>
      debtors.fold(Money.zero, (sum, debtor) => sum + debtor.remaining);

  int get count => debtors.length;

  @override
  List<Object?> get props => [debtors, matches, query];
}

final class DebtsError extends DebtsState {
  final Failure failure;

  const DebtsError({required this.failure});

  @override
  List<Object?> get props => [failure];
}
