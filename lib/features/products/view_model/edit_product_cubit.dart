import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/search_text.dart';
import '../data/products_repository.dart';
import '../model/product.dart';
import '../model/product_draft.dart';
import '../model/sale_mode.dart';
import 'edit_product_state.dart';
import 'new_product_state.dart' show ProductField;

class EditProductCubit extends Cubit<EditProductState> {
  final ProductsRepository repository;
  Set<String> _barcodes = const {};
  Set<String> _identities = const {};
  Set<String> _pieceNames = const {};

  EditProductCubit({required this.repository})
    : super(const EditProductState());

  String _identityKey(String brand, String grade, int sizeMl) =>
      '${SearchText.fold(brand)}|${SearchText.fold(grade)}|$sizeMl';

  Future<void> load(int id) async {
    final result = await repository.getAll();
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        EditProductState(status: EditProductStatus.failed, failure: failure),
      ),
      (products) {
        final product = products.where((p) => p.id == id).firstOrNull;
        if (product == null) {
          emit(const EditProductState(status: EditProductStatus.failed));
          return;
        }
        _barcodes = {
          for (final p in products)
            if (p.id != id) ?p.barcode,
        };
        _identities = {
          for (final p in products)
            if (p.id != id && !p.usedOil && !p.byPiece)
              _identityKey(p.brand, p.grade, p.sizeMl),
        };
        _pieceNames = {
          for (final p in products)
            if (p.id != id && p.byPiece) SearchText.fold(p.name ?? ''),
        };
        final input = _seed(product);
        emit(
          EditProductState(
            status: EditProductStatus.editing,
            product: product,
            input: input,
            initial: input,
            brands: {
              for (final p in products)
                if (p.brand.isNotEmpty) p.brand,
            }.toList()..sort(),
          ),
        );
      },
    );
  }

  void fieldChanged(ProductField field, String text) {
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
    final errors = <ProductField, FieldError>{};
    final draft = _validate(product, errors);
    if (draft == null) {
      emit(state.copyWith(errors: errors, status: EditProductStatus.editing));
      return;
    }
    await _write(
      () => repository.update(product.id, draft),
      EditProductStatus.saved,
    );
  }

  Future<void> reactivate() async {
    final product = state.product;
    if (product == null || state.isBusy) return;
    await _write(
      () => repository.reactivate(product.id),
      EditProductStatus.reactivated,
    );
  }

  Future<void> _write(
    Future<Either<Failure, Object>> Function() call,
    EditProductStatus done,
  ) async {
    emit(
      state.copyWith(errors: const {}, status: EditProductStatus.inProgress),
    );
    final result = await call();
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: EditProductStatus.failed,
          failure: () => failure,
        ),
        (_) => state.copyWith(status: done),
      ),
    );
  }

  Map<ProductField, String> _seed(Product product) {
    String pounds(Money? money) =>
        money == null ? '' : '${money.piasters ~/ 100}';
    final sizeMl = product.sizeMl;
    final size = sizeMl % 1000 == 0 ? '${sizeMl ~/ 1000}' : '${sizeMl / 1000}';
    if (product.usedOil) {
      return {
        ProductField.name: product.name ?? '',
        ProductField.size: size,
        ProductField.wholePrice: pounds(product.wholePrice),
      };
    }
    if (product.byPiece) {
      return {
        ProductField.name: product.name ?? '',
        ProductField.wholePrice: pounds(product.wholePrice),
        ProductField.minSealed: '${product.minSealed}',
      };
    }
    return {
      ProductField.name: product.name ?? '',
      ProductField.barcode: product.barcode ?? '',
      ProductField.brand: product.brand,
      ProductField.grade: product.grade,
      ProductField.size: size,
      ProductField.wholePrice: pounds(product.wholePrice),
      ProductField.literPrice: pounds(product.literPrice),
      ProductField.minSealed: '${product.minSealed}',
    };
  }

  ProductDraft? _validate(
    Product product,
    Map<ProductField, FieldError> errors,
  ) {
    String? word(ProductField field) {
      final value = state.text(field);
      if (value.isNotEmpty) return value;
      errors[field] = FieldError.required;
      return null;
    }

    int? whole(ProductField field, {bool needed = true}) {
      final value = state.text(field);
      if (value.isEmpty) {
        if (needed) errors[field] = FieldError.required;
        return null;
      }
      final number = DigitsInputFormatter.wholeNumber(value);
      if (number == null || number < 0) {
        errors[field] = FieldError.invalidNumber;
        return null;
      }
      return number;
    }

    Money? money(ProductField field) {
      final number = whole(field);
      return number == null ? null : Money.pounds(number);
    }

    Money? changed(Money? price, Money? stored) =>
        price == stored ? null : price;

    int? millilitres(ProductField field) {
      final value = state.text(field);
      if (value.isEmpty) {
        errors[field] = FieldError.required;
        return null;
      }
      final litres = double.tryParse(value);
      if (litres == null || litres <= 0) {
        errors[field] = FieldError.invalidNumber;
        return null;
      }
      return (litres * 1000).round();
    }

    if (product.usedOil) {
      final name = word(ProductField.name);
      final sizeMl = millilitres(ProductField.size);
      final wholePrice = money(ProductField.wholePrice);
      if (errors.isNotEmpty) return null;
      return ProductDraft(
        name: name,
        brand: '',
        grade: '',
        sizeMl: sizeMl!,
        saleMode: SaleMode.whole,
        cost: product.cost,
        wholePrice: wholePrice,
        sealedQty: product.sealedQty,
        looseMl: product.looseMl,
        minSealed: product.minSealed,
        usedOil: true,
      );
    }
    if (product.byPiece) {
      final name = word(ProductField.name);
      final wholePrice = money(ProductField.wholePrice);
      final minSealed = whole(ProductField.minSealed, needed: false) ?? 0;
      if (name != null && _pieceNames.contains(SearchText.fold(name))) {
        errors[ProductField.name] = FieldError.duplicateName;
      }
      if (costAbove(
        product.cost,
        sizeMl: pieceSizeMl,
        wholePrice: changed(wholePrice, product.wholePrice),
      ).whole) {
        errors[ProductField.wholePrice] = FieldError.costAbovePrice;
      }
      if (errors.isNotEmpty) return null;
      return ProductDraft(
        name: name,
        brand: '',
        grade: '',
        sizeMl: pieceSizeMl,
        saleMode: SaleMode.whole,
        cost: product.cost,
        wholePrice: wholePrice,
        sealedQty: product.sealedQty,
        looseMl: product.looseMl,
        minSealed: minSealed,
      );
    }
    final brand = word(ProductField.brand);
    final grade = word(ProductField.grade);
    final sizeMl = millilitres(ProductField.size);
    final wholePrice = state.shows(ProductField.wholePrice)
        ? money(ProductField.wholePrice)
        : null;
    final literPrice = state.shows(ProductField.literPrice)
        ? money(ProductField.literPrice)
        : null;
    final above = costAbove(
      product.cost,
      sizeMl: product.sizeMl,
      wholePrice: changed(wholePrice, product.wholePrice),
      literPrice: changed(literPrice, product.literPrice),
    );
    if (above.whole) {
      errors[ProductField.wholePrice] = FieldError.costAbovePrice;
    }
    if (above.liter) {
      errors[ProductField.literPrice] = FieldError.costAbovePrice;
    }
    final minSealed = whole(ProductField.minSealed, needed: false) ?? 0;
    final barcode = state.text(ProductField.barcode);
    if (_barcodes.contains(barcode)) {
      errors[ProductField.barcode] = FieldError.barcodeTaken;
    }
    if (brand != null &&
        grade != null &&
        sizeMl != null &&
        _identities.contains(_identityKey(brand, grade, sizeMl))) {
      errors[ProductField.grade] = FieldError.duplicateProduct;
    }
    if (errors.isNotEmpty) return null;
    final name = state.text(ProductField.name);
    return ProductDraft(
      name: name.isEmpty ? null : name,
      brand: brand!,
      grade: grade!,
      sizeMl: sizeMl!,
      saleMode: product.saleMode,
      cost: product.cost,
      wholePrice: wholePrice,
      literPrice: literPrice,
      sealedQty: product.sealedQty,
      looseMl: product.looseMl,
      minSealed: minSealed,
      barcode: barcode.isEmpty ? null : barcode,
    );
  }
}
