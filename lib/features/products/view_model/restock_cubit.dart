import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../data/products_repository.dart';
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
            input: {
              RestockField.cost: '${(product.cost.piasters / 100).round()}',
            },
          );
        },
      ),
    );
  }

  void fieldChanged(RestockField field, String text) {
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

  Future<void> submit() async {
    if (state.isBusy) return;
    final product = state.product;
    if (product == null) return;

    final errors = <RestockField, FieldError>{};
    final addedSealed = _whole(RestockField.addedSealed, errors);
    final addedLooseMl = state.showsLoose
        ? _loose(RestockField.loose, errors)
        : 0;
    final cost = _cost(RestockField.cost, errors);

    if (!errors.containsKey(RestockField.addedSealed) &&
        !errors.containsKey(RestockField.loose) &&
        (addedSealed ?? 0) + (addedLooseMl ?? 0) <= 0) {
      errors[RestockField.addedSealed] = FieldError.addedRequired;
    }

    if (errors.isNotEmpty) {
      emit(state.copyWith(errors: errors, status: RestockStatus.editing));
      return;
    }

    emit(state.copyWith(errors: const {}, status: RestockStatus.inProgress));
    final result = await repository.restock(
      product.id,
      addedSealed: addedSealed!,
      addedLooseMl: addedLooseMl!,
      cost: Money.pounds(cost!),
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

  int? _whole(RestockField field, Map<RestockField, FieldError> errors) {
    final value = state.text(field);
    if (value.isEmpty) return 0;
    final number = DigitsInputFormatter.wholeNumber(value);
    if (number == null || number < 0) {
      errors[field] = FieldError.invalidNumber;
      return null;
    }
    return number;
  }

  int? _loose(RestockField field, Map<RestockField, FieldError> errors) {
    final value = state.text(field);
    if (value.isEmpty) return 0;
    final litres = double.tryParse(value);
    if (litres == null || litres < 0) {
      errors[field] = FieldError.invalidNumber;
      return null;
    }
    return (litres * 1000).round();
  }

  int? _cost(RestockField field, Map<RestockField, FieldError> errors) {
    final value = state.text(field);
    if (value.isEmpty) {
      errors[field] = FieldError.required;
      return null;
    }
    final number = DigitsInputFormatter.wholeNumber(value);
    if (number == null || number < 0) {
      errors[field] = FieldError.invalidNumber;
      return null;
    }
    return number;
  }
}
