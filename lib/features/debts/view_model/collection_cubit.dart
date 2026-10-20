import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/field_error.dart';
import '../../sales/model/customer.dart';
import '../data/debts_repository.dart';
import '../model/statement.dart';
import 'collection_state.dart';

class CollectionCubit extends Cubit<CollectionState> {
  final DebtsRepository repository;

  CollectionCubit({required this.repository})
    : super(
        const CollectionState(
          statement: Statement(
            customer: Customer(id: 0, name: ''),
            open: [],
            paidOff: [],
            payments: [],
          ),
        ),
      );

  void start(Statement statement) =>
      emit(CollectionState(statement: statement));

  void amountChanged(String text) {
    if (state.amount == text || state.isBusy) return;
    emit(state.copyWith(amount: text, error: () => null));
  }

  void choose(bool choosing) {
    if (state.choosing == choosing || state.isBusy) return;
    emit(
      state.copyWith(choosing: choosing, saleId: () => null, error: () => null),
    );
  }

  void chooseInvoice(int saleId) {
    if (state.saleId == saleId || state.isBusy) return;
    emit(state.copyWith(saleId: () => saleId, error: () => null));
  }

  Future<void> submit() async {
    if (state.isBusy || state.needsPick) return;
    final error = _validate();
    if (error != null) {
      emit(
        state.copyWith(error: () => error, status: CollectionStatus.editing),
      );
      return;
    }
    emit(state.copyWith(status: CollectionStatus.inProgress));
    final result = await repository.addCollection(
      state.statement.customer.id,
      state.value!,
      saleId: state.saleId,
    );
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: CollectionStatus.failed,
          failure: () => failure,
        ),
        (closed) =>
            state.copyWith(status: CollectionStatus.saved, closed: closed),
      ),
    );
  }

  FieldError? _validate() {
    if (state.amount.trim().isEmpty) return FieldError.required;
    final typed = state.typed;
    if (typed == null || typed.piasters <= 0) return FieldError.invalidNumber;
    if (state.value != null) return null;
    return state.saleId == null
        ? FieldError.aboveRemaining
        : FieldError.aboveInvoiceRemaining;
  }
}
