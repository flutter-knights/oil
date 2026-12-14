import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../data/suppliers_repository.dart';
import '../model/supplier_account.dart';
import 'suppliers_state.dart';

class SuppliersCubit extends Cubit<SuppliersState> {
  final SuppliersRepository repository;
  StreamSubscription<Either<Failure, List<SupplierAccount>>>? _subscription;

  SuppliersCubit({required this.repository}) : super(const SuppliersLoading());

  void watch() {
    final previous = _subscription;
    _subscription = repository.watchAccounts().listen((result) {
      if (isClosed) return;
      emit(
        result.fold(
          (failure) => SuppliersError(failure: failure),
          (accounts) => SuppliersLoaded(accounts: accounts),
        ),
      );
    });
    previous?.cancel();
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
