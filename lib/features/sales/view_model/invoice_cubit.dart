import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/sales_repository.dart';
import 'invoice_state.dart';

class InvoiceCubit extends Cubit<InvoiceState> {
  final SalesRepository repository;

  InvoiceCubit({required this.repository}) : super(const InvoiceLoading());

  Future<void> load(int id) async {
    emit(const InvoiceLoading());
    await refresh(id);
  }

  Future<void> refresh(int id) async {
    final result = await repository.getInvoice(id);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => InvoiceError(failure: failure),
        (invoice) => InvoiceLoaded(invoice: invoice),
      ),
    );
  }
}
