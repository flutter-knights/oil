import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../data/suppliers_repository.dart';
import 'void_supplier_state.dart';

class VoidSupplierCubit extends Cubit<VoidSupplierState> {
  final SuppliersRepository repository;

  VoidSupplierCubit({required this.repository})
    : super(const VoidSupplierState());

  Future<void> voidInvoice(int id) => _run(() => repository.voidInvoice(id));

  Future<void> voidPayment(int id) => _run(() => repository.voidPayment(id));

  Future<void> _run(Future<Either<Failure, Unit>> Function() call) async {
    if (state.isBusy) return;
    emit(const VoidSupplierState(status: VoidSupplierStatus.inProgress));
    final result = await call();
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => VoidSupplierState(
          status: VoidSupplierStatus.failed,
          failure: failure,
        ),
        (_) => const VoidSupplierState(status: VoidSupplierStatus.voided),
      ),
    );
  }
}
