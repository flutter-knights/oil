import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/field_error.dart';
import '../../../core/utils/day_clock.dart';
import '../data/suppliers_repository.dart';
import '../model/supplier.dart';
import '../model/supplier_account.dart';
import '../model/supplier_drafts.dart';
import 'supplier_invoice_state.dart';

class SupplierInvoiceCubit extends Cubit<SupplierInvoiceState> {
  final SuppliersRepository repository;
  final DateTime Function() now;

  SupplierInvoiceCubit({required this.repository, this.now = DateTime.now})
    : super(
        SupplierInvoiceState(
          account: const SupplierAccount(
            supplier: Supplier(id: 0, name: ''),
            open: [],
            paidOff: [],
            payments: [],
          ),
          day: dateOnly(now()),
        ),
      );

  DateTime get today => dateOnly(now());

  void start(SupplierAccount account) =>
      emit(SupplierInvoiceState(account: account, day: today));

  void fieldChanged(SupplierInvoiceField field, String text) {
    if ((state.input[field] ?? '') == text) return;
    final errors = {...state.errors}..remove(field);
    if (field == SupplierInvoiceField.total &&
        errors[SupplierInvoiceField.paidNow] == FieldError.aboveTotal) {
      errors.remove(SupplierInvoiceField.paidNow);
    }
    emit(state.copyWith(input: {...state.input, field: text}, errors: errors));
  }

  void dayChanged(DateTime day) {
    final picked = dateOnly(day);
    if (picked.isAfter(today)) return;
    emit(state.copyWith(day: picked));
  }

  Future<void> submit() async {
    if (state.isBusy) return;
    final errors = <SupplierInvoiceField, FieldError>{};
    final total = state.total;
    final paidNow = state.paidNow;
    if (state.text(SupplierInvoiceField.total).isEmpty) {
      errors[SupplierInvoiceField.total] = FieldError.required;
    } else if (total == null) {
      errors[SupplierInvoiceField.total] = FieldError.invalidNumber;
    }
    if (paidNow == null) {
      errors[SupplierInvoiceField.paidNow] = FieldError.invalidNumber;
    } else if (total != null && paidNow.compareTo(total) > 0) {
      errors[SupplierInvoiceField.paidNow] = FieldError.aboveTotal;
    }
    if (errors.isNotEmpty) {
      emit(
        state.copyWith(errors: errors, status: SupplierInvoiceStatus.editing),
      );
      return;
    }
    emit(
      state.copyWith(
        errors: const {},
        status: SupplierInvoiceStatus.inProgress,
      ),
    );
    final result = await repository.addInvoice(
      SupplierInvoiceDraft(
        supplierId: state.account.supplier.id,
        createdAt: atClockOn(state.day, now()),
        total: total!,
        paidNow: paidNow!,
      ),
    );
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: SupplierInvoiceStatus.failed,
          failure: () => failure,
        ),
        (_) => state.copyWith(status: SupplierInvoiceStatus.saved),
      ),
    );
  }
}
