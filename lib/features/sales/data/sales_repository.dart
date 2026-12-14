import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/guard.dart';
import '../../products/model/oil_change.dart';
import '../model/costed_sale.dart';
import '../model/customer.dart';
import '../model/expense.dart';
import '../model/expense_draft.dart';
import '../model/invoice.dart';
import '../model/opening_debt_draft.dart';
import '../model/profit.dart';
import '../model/reminder.dart';
import '../model/reminder_draft.dart';
import '../model/sale_draft.dart';
import '../model/sale_summary.dart';
import '../model/void_preview.dart';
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

  Future<Either<Failure, List<CostedSale>>> getPeriodSales(
    DateTime start,
    DateTime end,
  ) => guard(() => local.getPeriodSales(start, end));

  Stream<Either<Failure, List<CostedSale>>> watchPeriodSales(
    DateTime start,
    DateTime end,
  ) => guardStream(() => local.watchPeriodSales(start, end));

  Stream<Either<Failure, List<Expense>>> watchPeriodExpenses(
    DateTime start,
    DateTime end,
  ) => guardStream(() => local.watchPeriodExpenses(start, end));

  Future<Either<Failure, Profit>> getProfit(DateTime start, DateTime end) =>
      guard(
        () async => Profit(
          sales: await local.getPeriodSales(start, end),
          expenses: await local.getPeriodExpenses(start, end),
        ),
      );

  Future<Either<Failure, List<Customer>>> getCustomers() =>
      guard(local.getCustomers);

  Future<Either<Failure, List<String>>> recentExpenseTitles() =>
      guard(local.recentExpenseTitles);

  Future<Either<Failure, Invoice>> getInvoice(int id) =>
      guard(() => local.getInvoice(id));

  Future<Either<Failure, VoidPreview>> voidPreview(int id) =>
      guard(() => local.voidPreview(id));

  Future<Either<Failure, Unit>> voidSale(int id) =>
      guard(() => local.voidSale(id).then((_) => unit));

  Future<Either<Failure, int>> add(SaleDraft draft) =>
      guard(() => local.add(draft));

  Stream<Either<Failure, List<Reminder>>> watchReminders({
    required DateTime sentSince,
  }) => guardStream(() => local.watchReminders(sentSince: sentSince));

  Future<Either<Failure, Unit>> setReminder(
    int saleId,
    OilKind kind,
    DateTime? remindOn, {
    String? phone,
    DateTime? sentAt,
  }) => guard(
    () => local
        .setReminder(saleId, kind, remindOn, phone: phone, sentAt: sentAt)
        .then((_) => unit),
  );

  Future<Either<Failure, int>> addReminder(ReminderDraft draft) =>
      guard(() => local.addReminder(draft));

  Future<Either<Failure, Unit>> rescheduleReminder(
    int id,
    DateTime? remindOn, {
    String? phone,
  }) => guard(
    () =>
        local.rescheduleReminder(id, remindOn, phone: phone).then((_) => unit),
  );

  Future<Either<Failure, Unit>> deleteReminder(int id) =>
      guard(() => local.deleteReminder(id).then((_) => unit));

  Future<Either<Failure, Unit>> setSentAt(int id, DateTime? at) =>
      guard(() => local.setSentAt(id, at).then((_) => unit));

  Future<Either<Failure, int>> addOpeningDebt(OpeningDebtDraft draft) =>
      guard(() => local.addOpeningDebt(draft));

  Future<Either<Failure, int>> addExpense(ExpenseDraft draft) =>
      guard(() => local.addExpense(draft));

  Future<Either<Failure, Unit>> updateExpense(int id, ExpenseDraft draft) =>
      guard(() => local.updateExpense(id, draft).then((_) => unit));

  Future<Either<Failure, Unit>> deleteExpense(int id) =>
      guard(() => local.deleteExpense(id).then((_) => unit));
}
