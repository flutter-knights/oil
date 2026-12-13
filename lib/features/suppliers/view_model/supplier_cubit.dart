import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/day_clock.dart';
import '../data/suppliers_repository.dart';
import '../model/supplier_account.dart';
import 'supplier_state.dart';

class SupplierCubit extends Cubit<SupplierState> {
  final SuppliersRepository repository;
  final DateTime Function() now;
  StreamSubscription<Either<Failure, SupplierAccount>>? _subscription;

  SupplierCubit({required this.repository, this.now = DateTime.now})
    : super(const SupplierLoading());

  void watch(int supplierId) {
    final previous = _subscription;
    _subscription = repository.watchAccount(supplierId).listen((result) {
      if (isClosed) return;
      emit(
        result.fold(
          (failure) => SupplierError(failure: failure),
          (account) =>
              SupplierLoaded(account: account, today: dateOnly(now())),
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
