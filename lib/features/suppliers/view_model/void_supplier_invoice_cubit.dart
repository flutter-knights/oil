import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/suppliers_repository.dart';
import 'void_supplier_state.dart';

class VoidSupplierInvoiceCubit extends Cubit<VoidSupplierState> {
  final SuppliersRepository repository;

  VoidSupplierInvoiceCubit({required this.repository})
    : super(const VoidSupplierState());

  Future<void> confirm(int invoiceId) async {
    if (state.isBusy) return;
    emit(const VoidSupplierState(status: VoidSupplierStatus.inProgress));
    final result = await repository.voidInvoice(invoiceId);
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
