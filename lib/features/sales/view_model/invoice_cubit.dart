import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/sales_repository.dart';
import 'invoice_state.dart';

class InvoiceCubit extends Cubit<InvoiceState> {
  final SalesRepository repository;
  final DateTime Function() now;

  InvoiceCubit({required this.repository, this.now = DateTime.now})
    : super(const InvoiceLoading());

  Future<void> load(int id) async {
    emit(const InvoiceLoading());
    final result = await repository.getInvoice(id);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => InvoiceError(failure: failure),
        (invoice) => InvoiceLoaded(
          invoice: invoice,
          nextChange: invoice.nextOilChange(now()),
        ),
      ),
    );
  }
}
