import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/guard.dart';
import '../../../core/utils/money.dart';
import '../model/supplier_account.dart';
import '../model/supplier_drafts.dart';
import 'suppliers_local_data_source.dart';

class SuppliersRepository {
  final SuppliersLocalDataSource local;

  const SuppliersRepository({required this.local});

  Stream<Either<Failure, List<SupplierAccount>>> watchAccounts() =>
      guardStream(local.watchAccounts);

  Stream<Either<Failure, SupplierAccount>> watchAccount(int supplierId) =>
      guardStream(() => local.watchAccount(supplierId));

  Future<Either<Failure, int>> addSupplier(SupplierDraft draft) =>
      guard(() => local.addSupplier(draft));

  Future<Either<Failure, int>> addInvoice(SupplierInvoiceDraft draft) =>
      guard(() => local.addInvoice(draft));

  Future<Either<Failure, Unit>> addPayment(int supplierId, Money amount) =>
      guard(() => local.addPayment(supplierId, amount).then((_) => unit));

  Future<Either<Failure, Unit>> voidInvoice(int invoiceId) =>
      guard(() => local.voidInvoice(invoiceId).then((_) => unit));

  Future<Either<Failure, Unit>> voidPayment(int paymentId) =>
      guard(() => local.voidPayment(paymentId).then((_) => unit));
}
