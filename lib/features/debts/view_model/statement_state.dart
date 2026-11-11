import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../sales/model/invoice.dart';
import '../model/statement.dart';

enum StatementSend { idle, inProgress, ready, failed }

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
  final StatementSend send;
  final bool full;
  final String? plate;
  final List<Invoice> invoices;
  final Failure? sendFailure;

  const StatementLoaded({
    required this.statement,
    required this.today,
    this.send = StatementSend.idle,
    this.full = false,
    this.plate,
    this.invoices = const [],
    this.sendFailure,
  });

  bool get isSending =>
      send == StatementSend.inProgress || send == StatementSend.ready;

  StatementLoaded copyWith({
    Statement? statement,
    DateTime? today,
    StatementSend? send,
    bool? full,
    List<Invoice>? invoices,
    Failure? sendFailure,
  }) => StatementLoaded(
    statement: statement ?? this.statement,
    today: today ?? this.today,
    send: send ?? this.send,
    full: full ?? this.full,
    plate: plate,
    invoices: invoices ?? this.invoices,
    sendFailure: sendFailure ?? this.sendFailure,
  );

  @override
  List<Object?> get props => [
    statement,
    today,
    send,
    full,
    plate,
    invoices,
    sendFailure,
  ];
}

final class StatementError extends StatementState {
  final Failure failure;

  const StatementError({required this.failure});

  @override
  List<Object?> get props => [failure];
}
