import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/field_error.dart';
import '../../../core/utils/day_clock.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/search_text.dart';
import '../data/suppliers_repository.dart';
import '../model/supplier_drafts.dart';
import 'new_supplier_state.dart';

class NewSupplierCubit extends Cubit<NewSupplierState> {
  final SuppliersRepository repository;
  final DateTime Function() now;

  NewSupplierCubit({required this.repository, this.now = DateTime.now})
    : super(NewSupplierState(owedSince: dateOnly(now())));

  DateTime get today => dateOnly(now());

  void start(List<String> names) => emit(state.copyWith(names: names));

  void fieldChanged(NewSupplierField field, String text) {
    if ((state.input[field] ?? '') == text) return;
    emit(
      state.copyWith(
        input: {...state.input, field: text},
        errors: {...state.errors}..remove(field),
      ),
    );
  }

  void owedSinceChanged(DateTime day) {
    final picked = dateOnly(day);
    if (picked.isAfter(today)) return;
    emit(state.copyWith(owedSince: picked));
  }

  Future<void> submit() async {
    if (state.isBusy) return;
    final errors = <NewSupplierField, FieldError>{};
    final name = state.text(NewSupplierField.name);
    final folded = SearchText.fold(name);
    if (name.isEmpty) {
      errors[NewSupplierField.name] = FieldError.required;
    } else if (state.names.any((taken) => SearchText.fold(taken) == folded)) {
      errors[NewSupplierField.name] = FieldError.duplicateSupplier;
    }
    final openingText = state.text(NewSupplierField.opening);
    final pounds = DigitsInputFormatter.wholeNumber(openingText);
    if (openingText.isNotEmpty && (pounds == null || pounds <= 0)) {
      errors[NewSupplierField.opening] = FieldError.invalidNumber;
    }
    if (errors.isNotEmpty) {
      emit(state.copyWith(errors: errors, status: NewSupplierStatus.editing));
      return;
    }
    final phone = state.text(NewSupplierField.phone);
    emit(
      state.copyWith(errors: const {}, status: NewSupplierStatus.inProgress),
    );
    final result = await repository.addSupplier(
      SupplierDraft(
        name: name,
        phone: phone.isEmpty ? null : phone,
        opening: pounds == null ? null : Money.pounds(pounds),
        owedSince: state.owedSince,
      ),
    );
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: NewSupplierStatus.failed,
          failure: () => failure,
        ),
        (id) => state.copyWith(status: NewSupplierStatus.saved, savedId: id),
      ),
    );
  }
}
