import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/sales_repository.dart';
import 'void_sale_state.dart';

class VoidSaleCubit extends Cubit<VoidSaleState> {
  final SalesRepository repository;
  int? _saleId;

  VoidSaleCubit({required this.repository}) : super(const VoidSaleState());

  Future<void> load(int id) async {
    _saleId = id;
    emit(const VoidSaleState(status: VoidSaleStatus.loading));
    final result = await repository.voidPreview(id);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) =>
            VoidSaleState(status: VoidSaleStatus.failed, failure: failure),
        (preview) =>
            VoidSaleState(status: VoidSaleStatus.ready, preview: preview),
      ),
    );
  }

  Future<void> confirm() async {
    final id = _saleId;
    if (id == null || state.preview == null || state.isBusy) return;
    emit(state.copyWith(status: VoidSaleStatus.inProgress));
    final result = await repository.voidSale(id);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: VoidSaleStatus.failed,
          failure: () => failure,
        ),
        (_) => state.copyWith(status: VoidSaleStatus.voided),
      ),
    );
  }
}
