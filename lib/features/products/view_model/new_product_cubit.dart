import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/search_text.dart';
import '../../settings/data/settings_repository.dart';
import '../data/products_repository.dart';
import '../model/product.dart';
import '../model/product_draft.dart';
import '../model/sale_mode.dart';
import 'new_product_state.dart';

const _costCompared = {
  ProductField.size,
  ProductField.cost,
  ProductField.wholePrice,
  ProductField.literPrice,
};

const _identified = {ProductField.brand, ProductField.grade, ProductField.size};

extension on Map<ProductField, FieldError> {
  Map<ProductField, FieldError> get withoutCostAbove =>
      {...this}..removeWhere((_, error) => error == FieldError.costAbovePrice);

  Map<ProductField, FieldError> clearedBy(ProductField field) => {...this}
    ..removeWhere(
      (key, error) =>
          key == field ||
          (_costCompared.contains(field) &&
              error == FieldError.costAbovePrice) ||
          (_identified.contains(field) && error == FieldError.duplicateProduct),
    );
}

class NewProductCubit extends Cubit<NewProductState> {
  final ProductsRepository repository;
  final SettingsRepository settingsRepository;
  Map<String, Product> _stopped = const {};
  Set<String> _active = const {};
  Set<String> _barcodes = const {};
  Set<String> _pieceNames = const {};
  String? _dismissed;

  NewProductCubit({required this.repository, required this.settingsRepository})
    : super(const NewProductState());

  Future<void> start() async {
    final (settings, loaded) = await (
      settingsRepository.get(),
      repository.getAll(),
    ).wait;
    if (isClosed) return;
    settings.fold((_) {}, (shop) {
      if (state.input.containsKey(ProductField.minSealed)) return;
      emit(
        state.copyWith(
          input: {
            ...state.input,
            ProductField.minSealed: DigitsInputFormatter.grouped(
              '${shop.defaultMinSealed}',
            ),
          },
        ),
      );
    });
    loaded.fold((_) {}, (products) {
      final oils = products.where((p) => !p.usedOil && !p.byPiece);
      _stopped = {
        for (final oil in oils)
          if (oil.isStopped) oil.foldedIdentity: oil,
      };
      _active = {
        for (final oil in oils)
          if (!oil.isStopped) oil.foldedIdentity,
      };
      _pieceNames = {
        for (final product in products)
          if (product.byPiece) SearchText.fold(product.name ?? ''),
      };
      _barcodes = {for (final product in products) ?product.barcode};
      emit(
        _withMatch(
          state.copyWith(
            brands: {
              for (final product in products)
                if (product.brand.isNotEmpty) product.brand,
            }.toList()..sort(),
            offersUsedOil: !products.any((product) => product.usedOil),
          ),
        ),
      );
    });
  }

  void fieldChanged(ProductField field, String text) {
    if ((state.input[field] ?? '') == text) return;
    emit(
      _withMatch(
        state.copyWith(
          input: {...state.input, field: text},
          errors: state.errors.clearedBy(field),
        ),
      ),
    );
  }

  void saleModeChanged(SaleMode saleMode) {
    emit(
      state.copyWith(
        saleMode: saleMode,
        errors: state.errors.withoutCostAbove
          ..remove(ProductField.wholePrice)
          ..remove(ProductField.literPrice)
          ..remove(ProductField.loose),
      ),
    );
  }

  void kindChanged(ProductKind kind) {
    emit(_withMatch(state.copyWith(kind: kind, errors: const {})));
  }

  void dismissMatch() {
    final match = state.match;
    if (match != null) _dismissed = match.foldedIdentity;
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

  NewProductState _withMatch(NewProductState next) {
    final brand = next.text(ProductField.brand);
    final grade = next.text(ProductField.grade);
    final sizeMl = next.sizeMl;
    if (next.kind != ProductKind.oil ||
        brand.isEmpty ||
        grade.isEmpty ||
        sizeMl == null) {
      return next.copyWith(match: () => null);
    }
    final key = identityKey(brand, grade, sizeMl);
    final offered = key != _dismissed && !_active.contains(key);
    return next.copyWith(match: () => offered ? _stopped[key] : null);
  }

  ProductDraft? _validate(Map<ProductField, FieldError> errors) {
    String? word(ProductField field) {
      final value = state.text(field);
      if (value.isNotEmpty) return value;
      errors[field] = FieldError.required;
      return null;
    }

    int? whole(
      ProductField field, {
      bool needed = true,
      bool positive = false,
    }) {
      final value = state.text(field);
      if (value.isEmpty) {
        if (needed) errors[field] = FieldError.required;
        return null;
      }
      final number = DigitsInputFormatter.wholeNumber(value);
      if (number == null || number < 0 || (positive && number == 0)) {
        errors[field] = FieldError.invalidNumber;
        return null;
      }
      return number;
    }

    Money? money(ProductField field, {bool positive = false}) {
      final number = whole(field, positive: positive);
      return number == null ? null : Money.pounds(number);
    }

    Money? price(ProductField field) => money(field, positive: true);

    int? millilitres(
      ProductField field, {
      bool needed = true,
      bool positive = false,
    }) {
      final value = state.text(field);
      if (value.isEmpty) {
        if (needed) errors[field] = FieldError.required;
        return null;
      }
      final litres = DigitsInputFormatter.decimalNumber(value);
      if (litres == null || litres < 0 || (positive && litres == 0)) {
        errors[field] = FieldError.invalidNumber;
        return null;
      }
      return (litres * 1000).round();
    }

    if (state.usedOil) {
      final name = word(ProductField.name);
      final sizeMl = millilitres(ProductField.size, positive: true);
      final wholePrice = price(ProductField.wholePrice);
      if (errors.isNotEmpty) return null;
      return ProductDraft(
        name: name,
        brand: '',
        grade: '',
        sizeMl: sizeMl!,
        saleMode: SaleMode.whole,
        cost: Money.zero,
        wholePrice: wholePrice,
        sealedQty: 0,
        looseMl: 0,
        minSealed: 0,
        usedOil: true,
      );
    }
    if (state.byPiece) {
      final name = word(ProductField.name);
      final cost = money(ProductField.cost);
      final wholePrice = price(ProductField.wholePrice);
      final sealed = whole(ProductField.sealed);
      final minSealed = whole(ProductField.minSealed, needed: false) ?? 0;
      if (name != null && _pieceNames.contains(SearchText.fold(name))) {
        errors[ProductField.name] = FieldError.duplicateName;
      }
      if (cost != null && costAbove(cost, wholePrice: wholePrice).whole) {
        errors[ProductField.cost] = FieldError.costAbovePrice;
      }
      if (errors.isNotEmpty) return null;
      return ProductDraft(
        name: name,
        brand: '',
        grade: '',
        sizeMl: pieceSizeMl,
        saleMode: SaleMode.whole,
        cost: cost!,
        wholePrice: wholePrice,
        sealedQty: sealed!,
        looseMl: 0,
        minSealed: minSealed,
      );
    }
    final brand = word(ProductField.brand);
    final grade = word(ProductField.grade);
    final sizeMl = millilitres(ProductField.size, positive: true);
    final cost = money(ProductField.cost);
    final wholePrice = state.shows(ProductField.wholePrice)
        ? price(ProductField.wholePrice)
        : null;
    final literPrice = state.shows(ProductField.literPrice)
        ? price(ProductField.literPrice)
        : null;
    final sealed = whole(ProductField.sealed);
    final looseMl = state.shows(ProductField.loose)
        ? millilitres(ProductField.loose, needed: false) ?? 0
        : 0;
    final minSealed = whole(ProductField.minSealed, needed: false) ?? 0;
    final barcode = state.text(ProductField.barcode);
    if (_barcodes.contains(barcode)) {
      errors[ProductField.barcode] = FieldError.barcodeTaken;
    }
    if (brand != null &&
        grade != null &&
        sizeMl != null &&
        _active.contains(identityKey(brand, grade, sizeMl))) {
      errors[ProductField.grade] = FieldError.duplicateProduct;
    }
    if (cost != null) {
      final above = costAbove(
        cost,
        sizeMl: sizeMl,
        wholePrice: wholePrice,
        literPrice: literPrice,
      );
      if (above.whole || above.liter) {
        errors[ProductField.cost] = FieldError.costAbovePrice;
      }
    }
    if (errors.isNotEmpty) return null;
    final name = state.text(ProductField.name);
    return ProductDraft(
      name: name.isEmpty ? null : name,
      brand: brand!,
      grade: grade!,
      sizeMl: sizeMl!,
      saleMode: state.saleMode,
      cost: cost!,
      wholePrice: wholePrice,
      literPrice: literPrice,
      sealedQty: sealed!,
      looseMl: looseMl,
      minSealed: minSealed,
      barcode: barcode.isEmpty ? null : barcode,
    );
  }
}
