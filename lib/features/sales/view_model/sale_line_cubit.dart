import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/field_error.dart';
import '../../../core/utils/money.dart';
import '../../products/model/product.dart';
import '../model/line_unit.dart';
import '../model/sale_line.dart';
import 'sale_line_state.dart';

class SaleLineCubit extends Cubit<SaleLineState> {
  SaleLineCubit() : super(const SaleLineState());

  void start({
    required List<Product> products,
    required List<SaleLine> earlierLines,
    SaleLine? initial,
  }) {
    emit(
      SaleLineState(
        products: products,
        earlierLines: earlierLines,
        product: initial?.product,
        unit: initial?.unit ?? LineUnit.whole,
        count: initial?.count ?? 1,
        price: _digits(initial?.unitPrice),
      ),
    );
  }

  void productSelected(Product product) {
    final picked = state.copyWith(
      product: () => product,
      errors: _without(SaleLineField.product),
    );
    _emitListPrice(picked.copyWith(unit: picked.units.first));
  }

  void barcodeScanned(String barcode) {
    final product = _withBarcode(barcode);
    if (product != null) {
      productSelected(product);
      return;
    }
    emit(
      state.copyWith(
        errors: {
          ...state.errors,
          SaleLineField.product: FieldError.unknownBarcode,
        },
      ),
    );
  }

  void searchSubmitted(String text) {
    final product = _withBarcode(text);
    if (product != null) productSelected(product);
  }

  void productCleared() {
    emit(state.copyWith(product: () => null, price: ''));
  }

  void unitChanged(LineUnit unit) => _emitListPrice(state.copyWith(unit: unit));

  void qtyChanged(int count) => emit(state.copyWith(count: count));

  void priceChanged(String text) {
    if (state.price == text) return;
    emit(state.copyWith(price: text, errors: _without(SaleLineField.price)));
  }

  void resetPrice() => _emitListPrice(state);

  void submit() {
    final errors = {
      if (state.product == null) SaleLineField.product: FieldError.required,
      if (state.price.trim().isEmpty)
        SaleLineField.price: FieldError.required
      else if (state.unitPrice == null)
        SaleLineField.price: FieldError.invalidNumber
      else if (state.line?.belowCost == true)
        SaleLineField.price: FieldError.priceBelowCost,
    };
    final line = errors.isEmpty ? state.line : null;
    emit(state.copyWith(errors: errors, result: () => line));
  }

  void _emitListPrice(SaleLineState next) {
    emit(
      next.copyWith(
        count: max(next.unit.minCount, next.count),
        price: _digits(next.listPrice),
        errors: {...next.errors}..remove(SaleLineField.price),
      ),
    );
  }

  Product? _withBarcode(String text) {
    final code = text.trim();
    return state.products
        .where((product) => product.barcode == code)
        .firstOrNull;
  }

  Map<SaleLineField, FieldError> _without(SaleLineField field) =>
      {...state.errors}..remove(field);

  static String _digits(Money? price) =>
      price == null ? '' : '${price.piasters ~/ 100}';
}
