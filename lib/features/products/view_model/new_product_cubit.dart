import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/search_text.dart';
import '../data/products_repository.dart';
import '../model/product.dart';
import '../model/product_draft.dart';
import '../model/sale_mode.dart';
import 'new_product_state.dart';

class NewProductCubit extends Cubit<NewProductState> {
  final ProductsRepository repository;
  List<Product> _stopped = const [];
  String? _dismissed;

  NewProductCubit({required this.repository}) : super(const NewProductState());

  Future<void> start() async {
    final result = await repository.getAll();
    if (isClosed) return;
    result.fold((_) {}, (products) {
      _stopped = [
        for (final product in products)
          if (product.isStopped) product,
      ];
      emit(
        state.copyWith(
          brands: {for (final product in products) product.brand}.toList()
            ..sort(),
          match: () => _matchFor(state.input),
        ),
      );
    });
  }

  void fieldChanged(ProductField field, String text) {
    if ((state.input[field] ?? '') == text) return;
    final input = {...state.input, field: text};
    emit(
      state.copyWith(
        input: input,
        errors: {...state.errors}..remove(field),
        match: () => _matchFor(input),
      ),
    );
  }

  void saleModeChanged(SaleMode saleMode) {
    emit(
      state.copyWith(
        saleMode: saleMode,
        errors: {...state.errors}
          ..remove(ProductField.wholePrice)
          ..remove(ProductField.literPrice)
          ..remove(ProductField.loose),
      ),
    );
  }

  void dismissMatch() {
    final match = state.match;
    if (match != null) _dismissed = _identity(match);
    emit(state.copyWith(match: () => null));
  }

  Future<void> submit() async {
    if (state.isBusy) return;
    final errors = <ProductField, FieldError>{};
    final draft = _validate(errors);
    if (draft == null) {
      emit(state.copyWith(errors: errors, status: NewProductStatus.editing));
      return;
    }
    await _save(() => repository.add(draft), NewProductStatus.saved);
  }

  Future<void> reactivateMatch() async {
    final match = state.match;
    if (match == null || state.isBusy) return;
    await _save(
      () => repository.reactivate(match.id),
      NewProductStatus.reactivated,
    );
  }

  Future<void> _save(
    Future<Either<Failure, Object>> Function() write,
    NewProductStatus done,
  ) async {
    emit(state.copyWith(errors: const {}, status: NewProductStatus.inProgress));
    final result = await write();
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: NewProductStatus.failed,
          failure: () => failure,
        ),
        (_) => state.copyWith(status: done),
      ),
    );
  }

  Product? _matchFor(Map<ProductField, String> input) {
    final brand = SearchText.fold(input[ProductField.brand] ?? '');
    final grade = SearchText.fold(input[ProductField.grade] ?? '');
    final litres = double.tryParse((input[ProductField.size] ?? '').trim());
    if (brand.isEmpty || grade.isEmpty || litres == null) return null;
    final sizeMl = (litres * 1000).round();
    for (final product in _stopped) {
      if (_identity(product) != _dismissed &&
          product.sizeMl == sizeMl &&
          SearchText.fold(product.brand) == brand &&
          SearchText.fold(product.grade) == grade) {
        return product;
      }
    }
    return null;
  }

  String _identity(Product product) => [
    SearchText.fold(product.brand),
    SearchText.fold(product.grade),
    product.sizeMl,
  ].join('|');

  ProductDraft? _validate(Map<ProductField, FieldError> errors) {
    String text(ProductField field) => (state.input[field] ?? '').trim();

    String? word(ProductField field) {
      final value = text(field);
      if (value.isEmpty) errors[field] = FieldError.required;
      return value.isEmpty ? null : value;
    }

    int? whole(ProductField field, {bool needed = true}) {
      final value = text(field);
      if (value.isEmpty) {
        if (needed) errors[field] = FieldError.required;
        return null;
      }
      final number = int.tryParse(value);
      if (number == null || number < 0) {
        errors[field] = FieldError.invalidNumber;
        return null;
      }
      return number;
    }

    int? millilitres(
      ProductField field, {
      bool needed = true,
      bool positive = false,
    }) {
      final value = text(field);
      if (value.isEmpty) {
        if (needed) errors[field] = FieldError.required;
        return null;
      }
      final litres = double.tryParse(value);
      if (litres == null || litres < 0 || (positive && litres == 0)) {
        errors[field] = FieldError.invalidNumber;
        return null;
      }
      return (litres * 1000).round();
    }

    final mode = state.saleMode;
    final brand = word(ProductField.brand);
    final grade = word(ProductField.grade);
    final sizeMl = millilitres(ProductField.size, positive: true);
    final cost = whole(ProductField.cost);
    final wholePrice = mode == SaleMode.liter
        ? null
        : whole(ProductField.wholePrice);
    final literPrice = mode == SaleMode.whole
        ? null
        : whole(ProductField.literPrice);
    final sealed = whole(ProductField.sealed);
    final looseMl = mode == SaleMode.whole
        ? 0
        : millilitres(ProductField.loose, needed: false) ?? 0;
    final minSealed = whole(ProductField.minSealed, needed: false) ?? 0;
    if (errors.isNotEmpty) return null;
    final name = text(ProductField.name);
    return ProductDraft(
      name: name.isEmpty ? null : name,
      brand: brand!,
      grade: grade!,
      sizeMl: sizeMl!,
      saleMode: mode,
      cost: Money.pounds(cost!),
      wholePrice: wholePrice == null ? null : Money.pounds(wholePrice),
      literPrice: literPrice == null ? null : Money.pounds(literPrice),
      sealedQty: sealed!,
      looseMl: looseMl,
      minSealed: minSealed,
    );
  }
}
