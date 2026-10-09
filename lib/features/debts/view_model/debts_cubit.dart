import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/search_text.dart';
import '../data/debts_repository.dart';
import '../model/statement.dart';
import 'debts_state.dart';

class DebtsCubit extends Cubit<DebtsState> {
  final DebtsRepository repository;
  StreamSubscription<Either<Failure, List<Statement>>>? _subscription;
  List<Statement> _debtors = const [];
  String _query = '';

  DebtsCubit({required this.repository}) : super(const DebtsLoading());

  void watch() {
    final previous = _subscription;
    _subscription = repository.watchDebtors().listen((result) {
      if (isClosed) return;
      result.fold(
        (failure) {
          _query = '';
          emit(DebtsError(failure: failure));
        },
        (debtors) {
          _debtors = debtors;
          if (debtors.isEmpty) _query = '';
          _emitLoaded();
        },
      );
    });
    previous?.cancel();
  }

  void search(String query) {
    _query = query;
    if (state is DebtsLoaded) _emitLoaded();
  }

  void _emitLoaded() {
    final query = SearchText.fold(_query);
    emit(
      DebtsLoaded(
        debtors: _debtors,
        matches: query.isEmpty
            ? _debtors
            : [
                for (final debtor in _debtors)
                  if (_matches(debtor, query)) debtor,
              ],
        query: _query,
      ),
    );
  }

  bool _matches(Statement debtor, String query) => [
    debtor.customer.name,
    ?debtor.customer.phone,
    for (final invoice in debtor.open) invoice.plate,
  ].any((field) => SearchText.fold(field).contains(query));

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
