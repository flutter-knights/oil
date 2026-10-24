import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/debts_repository.dart';
import 'void_collection_state.dart';

class VoidCollectionCubit extends Cubit<VoidCollectionState> {
  final DebtsRepository repository;

  VoidCollectionCubit({required this.repository})
    : super(const VoidCollectionState());

  Future<void> confirm(int paymentId) async {
    if (state.isBusy) return;
    emit(const VoidCollectionState(status: VoidCollectionStatus.inProgress));
    final result = await repository.voidCollection(paymentId);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => VoidCollectionState(
          status: VoidCollectionStatus.failed,
          failure: failure,
        ),
        (_) => const VoidCollectionState(status: VoidCollectionStatus.voided),
      ),
    );
  }
}
