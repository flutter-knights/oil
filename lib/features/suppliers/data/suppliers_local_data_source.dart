import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/day_clock.dart';
import '../../../core/utils/money.dart';
import '../model/supplier.dart';
import '../model/supplier_account.dart';
import '../model/supplier_drafts.dart';
import '../model/supplier_invoice.dart';
import '../model/supplier_payment.dart';

class SuppliersLocalDataSource {
  final AppDatabase db;

  SuppliersLocalDataSource({required this.db});

  Stream<List<SupplierAccount>> watchAccounts() =>
      _ledger().watch().map((rows) => _fold(rows)..sort(_byOwedThenName));

  Stream<SupplierAccount> watchAccount(int supplierId) =>
      _ledgerOf(supplierId).watch().map((rows) => _fold(rows).single);

  Future<int> addSupplier(SupplierDraft draft) {
    return db.transaction(() async {
      final id = await db
          .into(db.suppliers)
          .insert(
            SuppliersCompanion.insert(
              name: draft.name,
              phone: Value(draft.phone),
            ),
          );
      final opening = draft.opening;
      if (opening != null) {
        await db
            .into(db.supplierInvoices)
            .insert(
              SupplierInvoicesCompanion.insert(
                supplierId: id,
                createdAt: dateOnly(draft.owedSince),
                total: opening.piasters,
                isOpening: const Value(true),
              ),
            );
      }
      return id;
    });
  }

  Future<int> addInvoice(SupplierInvoiceDraft draft) async {
    if (draft.paidNow.compareTo(draft.total) > 0) {
      throw ArgumentError.value(draft.paidNow, 'paidNow');
    }
    return db.transaction(() async {
      final id = await db
          .into(db.supplierInvoices)
          .insert(
            SupplierInvoicesCompanion.insert(
              supplierId: draft.supplierId,
              createdAt: draft.createdAt,
              total: draft.total.piasters,
            ),
          );
      if (draft.paidNow.piasters > 0) {
        await _pay(
          draft.supplierId,
          draft.paidNow,
          draft.createdAt,
          'invoice',
          [(invoiceId: id, amount: draft.paidNow)],
        );
      }
      return id;
    });
  }

  Future<void> addPayment(int supplierId, Money amount) {
    return db.transaction(() async {
      final account = _fold(await _ledgerOf(supplierId).get()).single;
      final shares = account.split(amount);
      await _pay(supplierId, amount, DateTime.now(), 'payment', [
        for (final share in shares)
          (invoiceId: share.invoiceId, amount: share.amount),
      ]);
    });
  }

  Future<void> voidInvoice(int invoiceId) {
    return db.transaction(() async {
      final invoices = db.supplierInvoices;
      final invoice = await (db.select(
        invoices,
      )..where((row) => row.id.equals(invoiceId))).getSingleOrNull();
      if (invoice == null || invoice.voidedAt != null) return;
      final now = DateTime.now();
      await (db.update(invoices)..where((row) => row.id.equals(invoiceId)))
          .write(SupplierInvoicesCompanion(voidedAt: Value(now)));
      final allocations = db.supplierAllocations;
      final paying = db.selectOnly(allocations)
        ..addColumns([allocations.paymentId])
        ..where(allocations.invoiceId.equals(invoiceId));
      await (db.update(db.supplierPayments)
            ..where((row) => row.voidedAt.isNull() & row.id.isInQuery(paying)))
          .write(SupplierPaymentsCompanion(voidedAt: Value(now)));
    });
  }

  Future<void> voidPayment(int paymentId) async {
    await (db.update(db.supplierPayments)..where(
          (row) =>
              row.id.equals(paymentId) &
              row.source.equals('payment') &
              row.voidedAt.isNull(),
        ))
        .write(SupplierPaymentsCompanion(voidedAt: Value(DateTime.now())));
  }

  Future<void> _pay(
    int supplierId,
    Money amount,
    DateTime createdAt,
    String source,
    List<({int invoiceId, Money amount})> shares,
  ) async {
    final paymentId = await db
        .into(db.supplierPayments)
        .insert(
          SupplierPaymentsCompanion.insert(
            supplierId: supplierId,
            amount: amount.piasters,
            createdAt: createdAt,
            source: source,
          ),
        );
    for (final share in shares) {
      await db
          .into(db.supplierAllocations)
          .insert(
            SupplierAllocationsCompanion.insert(
              paymentId: paymentId,
              invoiceId: share.invoiceId,
              amount: share.amount.piasters,
            ),
          );
    }
  }

  JoinedSelectStatement _ledger() {
    final invoices = db.supplierInvoices;
    final allocations = db.supplierAllocations;
    final payments = db.supplierPayments;
    return db.select(db.suppliers).join([
      leftOuterJoin(invoices, invoices.supplierId.equalsExp(db.suppliers.id)),
      leftOuterJoin(allocations, allocations.invoiceId.equalsExp(invoices.id)),
      leftOuterJoin(payments, payments.id.equalsExp(allocations.paymentId)),
    ])..orderBy([
      OrderingTerm.asc(invoices.createdAt),
      OrderingTerm.asc(invoices.id),
      OrderingTerm.asc(allocations.id),
    ]);
  }

  JoinedSelectStatement _ledgerOf(int supplierId) =>
      _ledger()..where(db.suppliers.id.equals(supplierId));

  List<SupplierAccount> _fold(List<TypedResult> rows) {
    final ledgers = <int, _Ledger>{};
    for (final row in rows) {
      final supplier = row.readTable(db.suppliers);
      final ledger = ledgers.putIfAbsent(
        supplier.id,
        () => _Ledger(
          Supplier(id: supplier.id, name: supplier.name, phone: supplier.phone),
        ),
      );
      final invoice = row.readTableOrNull(db.supplierInvoices);
      if (invoice == null) continue;
      if (invoice.voidedAt == null) ledger.invoices[invoice.id] = invoice;
      final allocation = row.readTableOrNull(db.supplierAllocations);
      final payment = row.readTableOrNull(db.supplierPayments);
      if (allocation == null || payment == null) continue;
      ledger.add(invoice, Money(allocation.amount), payment);
    }
    return [for (final ledger in ledgers.values) ledger.account()];
  }
}

class _Ledger {
  final Supplier supplier;
  final invoices = <int, SupplierInvoiceRow>{};
  final paid = <int, Money>{};
  final payments = <int, SupplierPaymentRow>{};
  final shares = <int, List<SupplierShare>>{};

  _Ledger(this.supplier);

  void add(
    SupplierInvoiceRow invoice,
    Money amount,
    SupplierPaymentRow payment,
  ) {
    payments[payment.id] = payment;
    shares
        .putIfAbsent(payment.id, () => [])
        .add(
          SupplierShare(
            invoiceId: invoice.id,
            invoiceAt: invoice.createdAt,
            isOpening: invoice.isOpening,
            amount: amount,
          ),
        );
    if (payment.voidedAt != null) return;
    paid.update(invoice.id, (sum) => sum + amount, ifAbsent: () => amount);
  }

  SupplierAccount account() {
    final all = [
      for (final invoice in invoices.values)
        SupplierInvoice(
          id: invoice.id,
          createdAt: invoice.createdAt,
          total: Money(invoice.total),
          paid: paid[invoice.id] ?? Money.zero,
          isOpening: invoice.isOpening,
        ),
    ];
    final history = payments.values.toList()..sort((a, b) => _byTime(b, a));
    return SupplierAccount(
      supplier: supplier,
      open: [
        for (final invoice in all)
          if (invoice.remaining.piasters > 0) invoice,
      ],
      paidOff: [
        for (final invoice in all.reversed)
          if (invoice.remaining.piasters <= 0) invoice,
      ],
      payments: [
        for (final payment in history)
          SupplierPayment(
            id: payment.id,
            createdAt: payment.createdAt,
            amount: Money(payment.amount),
            shares: shares[payment.id]!,
            withInvoice: payment.source == 'invoice',
            isVoided: payment.voidedAt != null,
          ),
      ],
    );
  }
}

int _byTime(SupplierPaymentRow a, SupplierPaymentRow b) {
  final byTime = a.createdAt.compareTo(b.createdAt);
  return byTime != 0 ? byTime : a.id.compareTo(b.id);
}

int _byOwedThenName(SupplierAccount a, SupplierAccount b) {
  final byOwed = b.remaining.compareTo(a.remaining);
  if (byOwed != 0) return byOwed;
  final byName = a.supplier.name.compareTo(b.supplier.name);
  return byName != 0 ? byName : a.supplier.id.compareTo(b.supplier.id);
}
