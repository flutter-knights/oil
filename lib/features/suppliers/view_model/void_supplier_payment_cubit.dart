import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/suppliers_repository.dart';
import 'void_supplier_state.dart';

class VoidSupplierPaymentCubit extends Cubit<VoidSupplierState> {
  final SuppliersRepository repository;

  VoidSupplierPaymentCubit({required this.repository})
    : super(const VoidSupplierState());

  Future<void> confirm(int paymentId) async {
    if (state.isBusy) return;
    emit(const VoidSupplierState(status: VoidSupplierStatus.inProgress));
    final result = await repository.voidPayment(paymentId);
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
