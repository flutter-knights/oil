import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../sales/data/sales_repository.dart';
import '../../sales/model/invoice.dart';
import '../data/debts_repository.dart';
import '../model/statement.dart';
import 'statement_state.dart';

class StatementCubit extends Cubit<StatementState> {
  final DebtsRepository repository;
  final SalesRepository sales;
  final DateTime Function() now;
  StreamSubscription<Either<Failure, Statement>>? _subscription;

  StatementCubit({
    required this.repository,
    required this.sales,
    this.now = DateTime.now,
  }) : super(const StatementLoading());

  void watch(int customerId) {
    final previous = _subscription;
    _subscription = repository.watchStatement(customerId).listen((result) {
      if (isClosed) return;
      emit(
        result.fold((failure) => StatementError(failure: failure), (statement) {
          final current = state;
          final loaded = StatementLoaded(statement: statement, today: _today());
          return current is StatementLoaded
              ? loaded.copyWith(
                  send: current.send,
                  full: current.full,
                  invoices: current.invoices,
                  sendFailure: current.sendFailure,
                )
              : loaded;
        }),
      );
    });
    previous?.cancel();
  }

  Future<void> send({required bool full}) async {
    if (isClosed) return;
    final start = state;
    if (start is! StatementLoaded || start.isSending) return;
    emit(
      StatementLoaded(
        statement: start.statement,
        today: start.today,
        send: StatementSend.inProgress,
        full: full,
      ),
    );
    final invoices = <Invoice>[];
    final sources = full ? start.statement.allInvoices : start.statement.open;
    for (final source in sources) {
      final result = await sales.getInvoice(source.id);
      if (isClosed) return;
      final current = state;
      if (current is! StatementLoaded ||
          current.send != StatementSend.inProgress) {
        return;
      }
      final invoice = result.fold<Invoice?>((failure) {
        emit(
          current.copyWith(send: StatementSend.failed, sendFailure: failure),
        );
        return null;
      }, (invoice) => invoice);
      if (invoice == null) return;
      invoices.add(invoice);
    }
    if (isClosed) return;
    final current = state;
    if (current is! StatementLoaded ||
        current.send != StatementSend.inProgress) {
      return;
    }
    emit(
      current.copyWith(
        send: StatementSend.ready,
        full: full,
        invoices: invoices,
      ),
    );
  }

  void done() {
    final current = state;
    if (current is! StatementLoaded) return;
    emit(StatementLoaded(statement: current.statement, today: current.today));
  }

  DateTime _today() {
    final clock = now();
    return DateTime(clock.year, clock.month, clock.day);
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
