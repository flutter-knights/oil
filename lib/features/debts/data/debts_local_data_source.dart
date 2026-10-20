import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/error/failures.dart';
import '../../../core/utils/money.dart';
import '../../sales/model/customer.dart';
import '../model/allocation.dart';
import '../model/debt_invoice.dart';
import '../model/payment.dart';
import '../model/statement.dart';

class DebtsLocalDataSource {
  final AppDatabase db;

  const DebtsLocalDataSource({required this.db});

  Stream<List<Statement>> watchDebtors() {
    return _ledger().watch().map(
      (rows) => [
        for (final statement in _fold(rows))
          if (statement.remaining.piasters > 0) statement,
      ]..sort(_byDebtThenName),
    );
  }

  Future<List<Statement>> getStatements() async =>
      _fold(await _ledger().get())..sort(_byDebtThenName);

  Stream<Statement> watchStatement(int customerId) {
    return _ledgerOf(customerId).watch().map((rows) => _fold(rows).single);
  }

  Future<List<int>> addCollection(int customerId, Money amount, {int? saleId}) {
    return db.transaction(() async {
      final open = _fold(await _ledgerOf(customerId).get()).single.open;
      final allocations = saleId == null
          ? allocate(amount, open)
          : _directed(amount, saleId, open);
      final paymentId = await db
          .into(db.payments)
          .insert(
            PaymentsCompanion.insert(
              customerId: customerId,
              amount: amount.piasters,
              createdAt: DateTime.now(),
              source: 'collection',
            ),
          );
      for (final allocation in allocations) {
        await db
            .into(db.paymentAllocations)
            .insert(
              PaymentAllocationsCompanion.insert(
                paymentId: paymentId,
                saleId: allocation.saleId,
                amount: allocation.amount.piasters,
              ),
            );
      }
      final remaining = {
        for (final invoice in open) invoice.id: invoice.remaining,
      };
      return [
        for (final allocation in allocations)
          if (allocation.amount == remaining[allocation.saleId])
            allocation.saleId,
      ];
    });
  }

  List<Allocation> _directed(Money amount, int saleId, List<DebtInvoice> open) {
    final matches = open.where((invoice) => invoice.id == saleId);
    if (matches.isEmpty || amount.compareTo(matches.first.remaining) > 0) {
      throw const InvoiceClosedFailure('Invoice is not open for this amount.');
    }
    return [Allocation(saleId: saleId, amount: amount)];
  }

  Future<void> voidCollection(int paymentId) async {
    await (db.update(db.payments)..where(
          (row) =>
              row.id.equals(paymentId) &
              row.source.equals('collection') &
              row.voidedAt.isNull(),
        ))
        .write(PaymentsCompanion(voidedAt: Value(DateTime.now())));
  }

  JoinedSelectStatement _ledger() {
    final customers = db.customers;
    final sales = db.sales;
    final allocations = db.paymentAllocations;
    final payments = db.payments;
    return db.select(customers).join([
      leftOuterJoin(
        sales,
        sales.customerId.equalsExp(customers.id) &
            sales.isDebt.equals(true) &
            sales.voidedAt.isNull(),
      ),
      leftOuterJoin(allocations, allocations.saleId.equalsExp(sales.id)),
      leftOuterJoin(payments, payments.id.equalsExp(allocations.paymentId)),
    ])..orderBy([
      OrderingTerm.asc(sales.createdAt),
      OrderingTerm.asc(sales.id),
      OrderingTerm.asc(allocations.id),
    ]);
  }

  JoinedSelectStatement _ledgerOf(int customerId) =>
      _ledger()..where(db.customers.id.equals(customerId));

  List<Statement> _fold(List<TypedResult> rows) {
    final ledgers = <int, _Ledger>{};
    for (final row in rows) {
      final customer = row.readTable(db.customers);
      final ledger = ledgers.putIfAbsent(
        customer.id,
        () => _Ledger(
          Customer(id: customer.id, name: customer.name, phone: customer.phone),
        ),
      );
      final sale = row.readTableOrNull(db.sales);
      if (sale == null) continue;
      ledger.sales[sale.id] = sale;
      final allocation = row.readTableOrNull(db.paymentAllocations);
      final payment = row.readTableOrNull(db.payments);
      if (allocation == null || payment == null) continue;
      ledger.add(sale.id, Money(allocation.amount), payment);
    }
    return [for (final ledger in ledgers.values) ledger.statement()];
  }
}

class _Ledger {
  final Customer customer;
  final sales = <int, SaleRow>{};
  final paid = <int, Money>{};
  final latest = <int, ({Money amount, PaymentRow payment})>{};
  final payments = <int, PaymentRow>{};
  final splits = <int, List<Allocation>>{};

  _Ledger(this.customer);

  void add(int saleId, Money amount, PaymentRow payment) {
    payments[payment.id] = payment;
    splits
        .putIfAbsent(payment.id, () => [])
        .add(Allocation(saleId: saleId, amount: amount));
    if (payment.voidedAt != null) return;
    paid.update(saleId, (sum) => sum + amount, ifAbsent: () => amount);
    final current = latest[saleId];
    if (current == null || _byTime(payment, current.payment) > 0) {
      latest[saleId] = (amount: amount, payment: payment);
    }
  }

  Statement statement() {
    final invoices = sales.values.map(_invoice).toList();
    final history = payments.values.toList()..sort((a, b) => _byTime(b, a));
    return Statement(
      customer: customer,
      open: [
        for (final invoice in invoices)
          if (invoice.remaining.piasters > 0) invoice,
      ],
      paidOff: [
        for (final invoice in invoices.reversed)
          if (invoice.remaining.piasters <= 0) invoice,
      ],
      payments: [
        for (final payment in history)
          Payment(
            id: payment.id,
            createdAt: payment.createdAt,
            amount: Money(payment.amount),
            allocations: splits[payment.id]!,
            isVoided: payment.voidedAt != null,
            isCollection: payment.source == 'collection',
          ),
      ],
    );
  }

  DebtInvoice _invoice(SaleRow sale) {
    final last = latest[sale.id];
    return DebtInvoice(
      id: sale.id,
      createdAt: sale.createdAt,
      plate: sale.plate!,
      total: Money(sale.total),
      paid: paid[sale.id] ?? Money.zero,
      latest: last == null
          ? null
          : (amount: last.amount, paidAt: last.payment.createdAt),
    );
  }
}

int _byTime(PaymentRow a, PaymentRow b) {
  final byTime = a.createdAt.compareTo(b.createdAt);
  return byTime != 0 ? byTime : a.id.compareTo(b.id);
}

int _byDebtThenName(Statement a, Statement b) {
  final byDebt = b.remaining.compareTo(a.remaining);
  if (byDebt != 0) return byDebt;
  final byName = a.customer.name.compareTo(b.customer.name);
  return byName != 0 ? byName : a.customer.id.compareTo(b.customer.id);
}
