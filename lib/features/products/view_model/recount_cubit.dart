import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/field_error.dart';
import '../data/products_repository.dart';
import '../model/product.dart';
import '../model/sale_mode.dart';
import 'recount_state.dart';

class RecountCubit extends Cubit<RecountState> {
  final ProductsRepository repository;

  RecountCubit({required this.repository}) : super(const RecountState());

  Future<void> load(int id) async {
    emit(const RecountState(status: RecountStatus.loading));
    final result = await repository.getById(id);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) =>
            RecountState(status: RecountStatus.failed, failure: failure),
        (product) {
          if (product == null || product.usedOil) {
            return const RecountState(status: RecountStatus.notFound);
          }
          return RecountState(
            status: RecountStatus.editing,
            product: product,
            input: _seed(product),
          );
        },
      ),
    );
  }

  void fieldChanged(RecountField field, String text) {
    if ((state.input[field] ?? '') == text) return;
    emit(
      state.copyWith(
        input: {...state.input, field: text},
        errors: state.errors.containsKey(field)
            ? ({...state.errors}..remove(field))
            : null,
      ),
    );
  }

  void cancelConfirmation() {
    emit(state.copyWith(status: RecountStatus.editing));
  }

  Future<void> submit({bool confirmed = false}) async {
    if (state.isBusy) return;
    final product = state.product;
    if (product == null) return;

    FieldError unread(RecountField field) => state.text(field).isEmpty
        ? FieldError.required
        : FieldError.invalidNumber;
    final errors = {
      if (state.countedSealed == null)
        RecountField.sealed: unread(RecountField.sealed),
      if (state.showsLoose && state.countedLooseMl == null)
        RecountField.loose: unread(RecountField.loose),
    };
    if (errors.isNotEmpty) {
      emit(state.copyWith(errors: errors, status: RecountStatus.editing));
      return;
    }
    if (!state.hasChange) return;

    if (!confirmed && _isLargeDelta(product, state.countedSealed!)) {
      emit(state.copyWith(status: RecountStatus.confirmLargeDelta));
      return;
    }

    emit(state.copyWith(errors: const {}, status: RecountStatus.inProgress));
    final result = await repository.setStock(product.id, state.after);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: RecountStatus.failed,
          failure: () => failure,
        ),
        (_) => state.copyWith(status: RecountStatus.saved),
      ),
    );
  }

  bool _isLargeDelta(Product product, int countedSealed) {
    final drop = product.sealedQty - countedSealed;
    return drop > max(product.minSealed, 1) ||
        (product.sealedQty > 0 && countedSealed == 0);
  }

  Map<RecountField, String> _seed(Product product) {
    final sealed = product.sealedQty < 0 ? 0 : product.sealedQty;
    final looseMl = product.looseMl < 0 ? 0 : product.looseMl;
    final loose = looseMl % 1000 == 0
        ? '${looseMl ~/ 1000}'
        : '${looseMl / 1000}';
    return {
      RecountField.sealed: '$sealed',
      if (product.saleMode != SaleMode.whole || product.looseMl != 0)
        RecountField.loose: loose,
    };
  }
}
