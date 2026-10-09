import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/guard.dart';
import '../model/customer.dart';
import '../model/expense.dart';
import '../model/expense_draft.dart';
import '../model/invoice.dart';
import '../model/sale_draft.dart';
import '../model/sale_summary.dart';
import 'sales_local_data_source.dart';

class SalesRepository {
  final SalesLocalDataSource local;

  const SalesRepository({required this.local});

  Stream<Either<Failure, List<SaleSummary>>> watchDay(DateTime day) =>
      guardStream(() => local.watchDay(day));

  Stream<Either<Failure, int>> watchMonthCustomers(DateTime month) =>
      guardStream(() => local.watchMonthCustomers(month));

  Stream<Either<Failure, List<Expense>>> watchExpenses(DateTime day) =>
      guardStream(() => local.watchExpenses(day));

  Future<Either<Failure, List<Customer>>> getCustomers() =>
      guard(local.getCustomers);

  Future<Either<Failure, List<String>>> recentExpenseTitles() =>
      guard(local.recentExpenseTitles);

  Future<Either<Failure, Invoice>> getInvoice(int id) =>
      guard(() => local.getInvoice(id));

  Future<Either<Failure, int>> add(SaleDraft draft) =>
      guard(() => local.add(draft));

  Future<Either<Failure, int>> addExpense(ExpenseDraft draft) =>
      guard(() => local.addExpense(draft));

  Future<Either<Failure, Unit>> updateExpense(int id, ExpenseDraft draft) =>
      guard(() => local.updateExpense(id, draft).then((_) => unit));

  Future<Either<Failure, Unit>> deleteExpense(int id) =>
      guard(() => local.deleteExpense(id).then((_) => unit));
}
