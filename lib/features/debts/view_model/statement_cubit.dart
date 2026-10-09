import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../data/debts_repository.dart';
import '../model/statement.dart';
import 'statement_state.dart';

class StatementCubit extends Cubit<StatementState> {
  final DebtsRepository repository;
  final DateTime Function() now;
  StreamSubscription<Either<Failure, Statement>>? _subscription;

  StatementCubit({required this.repository, this.now = DateTime.now})
    : super(const StatementLoading());

  void watch(int customerId) {
    final previous = _subscription;
    _subscription = repository.watchStatement(customerId).listen((result) {
      if (isClosed) return;
      emit(
        result.fold(
          (failure) => StatementError(failure: failure),
          (statement) => StatementLoaded(statement: statement, today: _today()),
        ),
      );
    });
    previous?.cancel();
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
