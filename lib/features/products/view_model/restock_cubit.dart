import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../data/products_repository.dart';
import '../model/product.dart';
import 'restock_state.dart';

class RestockCubit extends Cubit<RestockState> {
  final ProductsRepository repository;

  RestockCubit({required this.repository}) : super(const RestockState());

  Future<void> load(int id) async {
    emit(const RestockState(status: RestockStatus.loading));
    final result = await repository.getById(id);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) =>
            RestockState(status: RestockStatus.failed, failure: failure),
        (product) {
          if (product == null || product.usedOil) {
            return const RestockState(status: RestockStatus.notFound);
          }
          return RestockState(
            status: RestockStatus.editing,
            product: product,
            input: {RestockField.cost: '${product.cost.piasters ~/ 100}'},
          );
        },
      ),
    );
  }

  void fieldChanged(RestockField field, String text) {
    if ((state.input[field] ?? '') == text) return;
    final errors = state.errors.containsKey(field)
        ? ({...state.errors}..remove(field))
        : state.errors;
    emit(
      state.copyWith(
        input: {...state.input, field: text},
        errors: errors,
        quantityError: () => null,
      ),
    );
  }

  Future<void> submit() async {
    if (state.isBusy) return;
    final product = state.product;
    if (product == null) return;

    final errors = <RestockField, FieldError>{};
    final addedSealed = state.addedSealed;
    final addedLooseMl = state.addedLooseMl;
    if (addedSealed == null) {
      errors[RestockField.addedSealed] = FieldError.invalidNumber;
    }
    if (addedLooseMl == null) {
      errors[RestockField.loose] = FieldError.invalidNumber;
    }
    final cost = _cost(product, errors);

    final quantityError =
        addedSealed != null &&
            addedLooseMl != null &&
            addedSealed + addedLooseMl <= 0
        ? FieldError.addedRequired
        : null;

    if (errors.isNotEmpty || quantityError != null) {
      emit(
        state.copyWith(
          errors: errors,
          quantityError: () => quantityError,
          status: RestockStatus.editing,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        errors: const {},
        quantityError: () => null,
        status: RestockStatus.inProgress,
      ),
    );
    final result = await repository.restock(
      product.id,
      addedSealed: addedSealed!,
      addedLooseMl: addedLooseMl!,
      cost: cost!,
    );
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: RestockStatus.failed,
          failure: () => failure,
        ),
        (_) => state.copyWith(status: RestockStatus.saved),
      ),
    );
  }

  Money? _cost(Product product, Map<RestockField, FieldError> errors) {
    final value = state.text(RestockField.cost);
    if (value.isEmpty) {
      errors[RestockField.cost] = FieldError.required;
      return null;
    }
    final number = DigitsInputFormatter.wholeNumber(value);
    if (number == null || number < 0) {
      errors[RestockField.cost] = FieldError.invalidNumber;
      return null;
    }
    final cost = Money.pounds(number);
    if (cost == product.cost) return cost;
    final above = costAbove(
      cost,
      sizeMl: product.sizeMl,
      wholePrice: product.wholePrice,
      literPrice: product.literPrice,
    );
    if (above.whole || above.liter) {
      errors[RestockField.cost] = FieldError.costAbovePrice;
    }
    return cost;
  }
}
