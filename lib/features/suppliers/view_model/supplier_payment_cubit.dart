import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/field_error.dart';
import '../data/suppliers_repository.dart';
import '../model/supplier.dart';
import '../model/supplier_account.dart';
import 'supplier_payment_state.dart';

class SupplierPaymentCubit extends Cubit<SupplierPaymentState> {
  final SuppliersRepository repository;

  SupplierPaymentCubit({required this.repository})
    : super(
        const SupplierPaymentState(
          account: SupplierAccount(
            supplier: Supplier(id: 0, name: ''),
            open: [],
            paidOff: [],
            payments: [],
          ),
        ),
      );

  void start(SupplierAccount account) =>
      emit(SupplierPaymentState(account: account));

  void amountChanged(String text) {
    if (state.amount == text || state.isBusy) return;
    emit(state.copyWith(amount: text, error: () => null));
  }

  Future<void> submit() async {
    if (state.isBusy) return;
    final error = _validate();
    if (error != null) {
      emit(
        state.copyWith(
          error: () => error,
          status: SupplierPaymentStatus.editing,
        ),
      );
      return;
    }
    emit(state.copyWith(status: SupplierPaymentStatus.inProgress));
    final result = await repository.addPayment(
      state.account.supplier.id,
      state.value!,
    );
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: SupplierPaymentStatus.failed,
          failure: () => failure,
        ),
        (_) => state.copyWith(status: SupplierPaymentStatus.saved),
      ),
    );
  }

  FieldError? _validate() {
    if (state.amount.trim().isEmpty) return FieldError.required;
    final typed = state.typed;
    if (typed == null || typed.piasters <= 0) return FieldError.invalidNumber;
    return state.value == null ? FieldError.aboveOwed : null;
  }
}
