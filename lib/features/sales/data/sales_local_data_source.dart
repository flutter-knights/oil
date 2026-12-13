import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/day_clock.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/search_text.dart';
import '../../products/model/oil_change.dart';
import '../../products/model/product.dart';
import '../model/costed_sale.dart';
import '../model/customer.dart';
import '../model/expense.dart';
import '../model/expense_draft.dart';
import '../model/invoice.dart';
import '../model/line_unit.dart';
import '../model/opening_debt_draft.dart';
import '../model/reminder.dart';
import '../model/reminder_draft.dart';
import '../model/sale_draft.dart';
import '../model/sale_line.dart';
import '../model/sale_summary.dart';
import '../model/stock.dart';
import '../model/void_preview.dart';

class SalesLocalDataSource {
  final AppDatabase db;

  const SalesLocalDataSource({required this.db});

  Stream<List<SaleSummary>> watchDay(DateTime day) {
    final sales = db.sales;
    final customers = db.customers;
    final lines = db.saleLines;
    final paid = _paid();
    final lineCount = subqueryExpression<int>(
      db.selectOnly(lines)
        ..addColumns([countAll()])
        ..where(lines.saleId.equalsExp(sales.id)),
    );
    final query =
        db.select(sales).join([
            innerJoin(customers, customers.id.equalsExp(sales.customerId)),
          ])
          ..addColumns([paid, lineCount])
          ..where(_onDay(sales.createdAt, day) & lineCount.isBiggerThanValue(0))
          ..orderBy([
            OrderingTerm.desc(sales.createdAt),
            OrderingTerm.desc(sales.id),
          ]);
    return query.map((row) {
      final sale = row.readTable(sales);
      return SaleSummary(
        id: sale.id,
        customerName: row.readTable(customers).name,
        createdAt: sale.createdAt,
        total: Money(sale.total),
        isDebt: sale.isDebt,
        plate: sale.plate,
        paid: Money(row.read(paid) ?? 0),
        lineCount: row.read(lineCount) ?? 0,
        isVoided: sale.voidedAt != null,
      );
    }).watch();
  }

  Stream<int> watchMonthCustomers(DateTime month) {
    final sales = db.sales;
    final customers = sales.customerId.count(distinct: true);
    final query = db.selectOnly(sales)
      ..addColumns([customers])
      ..where(
        _inMonth(sales.createdAt, month) &
            sales.voidedAt.isNull() &
            db.hasLines(),
      );
    return query.map((row) => row.read(customers) ?? 0).watchSingle();
  }

  Stream<List<Expense>> watchExpenses(DateTime day) {
    final query = db.select(db.expenses)
      ..where((row) => _onDay(row.spentAt, day))
      ..orderBy([
        (row) => OrderingTerm.asc(row.spentAt),
        (row) => OrderingTerm.asc(row.id),
      ]);
    return query
        .map(
          (row) => Expense(
            id: row.id,
            spentAt: row.spentAt,
            amount: Money(row.amount),
            title: row.title,
          ),
        )
        .watch();
  }

  Future<List<CostedSale>> getPeriodSales(DateTime start, DateTime end) async {
    final (query, paid) = _periodSales(start, end);
    return _costed(await query.get(), paid);
  }

  Stream<List<CostedSale>> watchPeriodSales(DateTime start, DateTime end) {
    final (query, paid) = _periodSales(start, end);
    return query.watch().map((rows) => _costed(rows, paid));
  }

  Future<List<Expense>> getPeriodExpenses(DateTime start, DateTime end) =>
      _periodExpenses(start, end).get();

  Stream<List<Expense>> watchPeriodExpenses(DateTime start, DateTime end) =>
      _periodExpenses(start, end).watch();

  Future<List<Customer>> getCustomers() async {
    final rows = await (db.select(
      db.customers,
    )..orderBy([(row) => OrderingTerm.asc(row.name)])).get();
    final sales = db.sales;
    final lastUsed = sales.id.max();
    final used =
        await (db.selectOnly(sales)
              ..addColumns([sales.customerId, sales.plate, lastUsed])
              ..where(
                sales.plate.isNotNull() &
                    sales.plate.isNotValue('') &
                    sales.voidedAt.isNull(),
              )
              ..groupBy([sales.customerId, sales.plate])
              ..orderBy([OrderingTerm.desc(lastUsed)]))
            .get();
    final plates = <int, List<String>>{};
    for (final row in used) {
      plates
          .putIfAbsent(row.read(sales.customerId)!, () => [])
          .add(row.read(sales.plate)!);
    }
    return [
      for (final row in rows)
        Customer(
          id: row.id,
          name: row.name,
          phone: row.phone,
          plates: plates[row.id] ?? const [],
        ),
    ];
  }

  Future<List<String>> recentExpenseTitles() {
    final expenses = db.expenses;
    final title = expenses.title;
    final query = db.selectOnly(expenses)
      ..addColumns([title])
      ..where(title.isNotNull() & title.isNotValue(''))
      ..groupBy([title])
      ..orderBy([
        OrderingTerm.desc(expenses.spentAt.max()),
        OrderingTerm.desc(expenses.id.max()),
      ])
      ..limit(4);
    return query.map((row) => row.read(title)!).get();
  }

  Future<Invoice> getInvoice(int id) async {
    final sales = db.sales;
    final customers = db.customers;
    final lines = db.saleLines;
    final products = db.products;
    final paid = _paid();
    final saleQuery =
        db.select(sales).join([
            innerJoin(customers, customers.id.equalsExp(sales.customerId)),
          ])
          ..addColumns([paid])
          ..where(sales.id.equals(id));
    final lineQuery =
        db.select(lines).join([
            innerJoin(products, products.id.equalsExp(lines.productId)),
          ])
          ..where(lines.saleId.equals(id))
          ..orderBy([OrderingTerm.asc(lines.id)]);
    final saleRow = await saleQuery.getSingle();
    final sale = saleRow.readTable(sales);
    final customer = saleRow.readTable(customers);
    final invoiceLines = await lineQuery
        .map(
          (row) => _invoiceLine(row.readTable(lines), row.readTable(products)),
        )
        .get();
    final reminders = await (db.select(
      db.reminders,
    )..where((row) => row.saleId.equals(id) & _live(row))).get();
    return Invoice(
      id: sale.id,
      customerId: sale.customerId,
      createdAt: sale.createdAt,
      customerName: customer.name,
      customerPhone: customer.phone,
      plate: sale.plate == '' ? null : sale.plate,
      isDebt: sale.isDebt,
      total: Money(sale.total),
      paid: Money(saleRow.read(paid) ?? 0),
      lines: invoiceLines,
      isVoided: sale.voidedAt != null,
      owed: await _owed(sale.customerId),
      reminders: {
        for (final row in reminders)
          OilKind.values.byName(row.kind): (
            remindOn: row.remindOn,
            sentAt: row.sentAt,
          ),
      },
    );
  }

  InvoiceLine _invoiceLine(SaleLineRow line, ProductRow product) => InvoiceLine(
    productId: line.productId,
    name: product.name,
    brand: product.brand,
    grade: product.grade,
    sizeMl: product.sizeMl,
    unit: LineUnit.values.byName(line.unit),
    qty: line.qty,
    unitPrice: Money(line.unitPrice),
    usedOil: product.usedOil,
  );

  Future<Money> _owed(int customerId) async {
    final sales = db.sales;
    final paid = _paid();
    final rows =
        await (db.selectOnly(sales)
              ..addColumns([sales.total, paid])
              ..where(
                sales.customerId.equals(customerId) &
                    sales.isDebt.equals(true) &
                    sales.voidedAt.isNull(),
              ))
            .get();
    return rows.fold<Money>(Money.zero, (sum, row) {
      final settled = row.read(paid) ?? 0;
      final left = row.read(sales.total)! - settled;
      return left > 0 ? sum + Money(left) : sum;
    });
  }

  Future<int> add(SaleDraft draft) {
    return db.transaction(() async {
      final now = draft.soldAt ?? DateTime.now();
      final customerId = await _customerId(
        draft.customerId,
        draft.customerName,
        draft.phone,
      );
      final saleId = await db
          .into(db.sales)
          .insert(
            SalesCompanion.insert(
              customerId: customerId,
              createdAt: now,
              total: draft.total.piasters,
              isDebt: draft.isDebt,
              plate: Value(draft.plate),
            ),
          );
      for (final line in draft.lines) {
        await db
            .into(db.saleLines)
            .insert(
              SaleLinesCompanion.insert(
                saleId: saleId,
                productId: line.product.id,
                unit: line.unit.name,
                qty: line.qty,
                listPrice: line.listPrice.piasters,
                unitPrice: line.unitPrice.piasters,
                costSnapshot: line.unitCost.piasters,
              ),
            );
        await _takeStock(line);
      }
      final paid = draft.paidNow.piasters;
      if (draft.isDebt && paid > 0) {
        final paymentId = await db
            .into(db.payments)
            .insert(
              PaymentsCompanion.insert(
                customerId: customerId,
                amount: paid,
                createdAt: now,
                source: 'sale',
              ),
            );
        await db
            .into(db.paymentAllocations)
            .insert(
              PaymentAllocationsCompanion.insert(
                paymentId: paymentId,
                saleId: saleId,
                amount: paid,
              ),
            );
      }
      final hasPlate = draft.plate?.trim().isNotEmpty ?? false;
      for (final kind in draft.visits.keys) {
        final on = draft.remindOn[kind];
        if (on == null && !hasPlate) continue;
        await _clearCar(customerId, draft.plate, kind, by: saleId);
        if (on != null) {
          await _writeReminder(
            saleId,
            kind,
            on,
            customerId: customerId,
            plate: draft.plate,
            changedOn: dateOnly(now),
          );
        }
      }
      return saleId;
    });
  }

  Future<void> setReminder(
    int saleId,
    OilKind kind,
    DateTime? remindOn, {
    String? phone,
    DateTime? sentAt,
  }) {
    return db.transaction(() async {
      final sale = await (db.select(
        db.sales,
      )..where((row) => row.id.equals(saleId))).getSingle();
      final typed = phone?.trim() ?? '';
      if (typed.isNotEmpty) await _setPhone(sale.customerId, typed);
      if (sale.voidedAt != null) return;
      final stored = await _liveReminder(saleId, kind);
      if (remindOn == null) {
        if (stored != null) {
          await (db.delete(
            db.reminders,
          )..where((row) => row.id.equals(stored.id))).go();
        }
        return;
      }
      if (stored != null && daysBetween(stored.remindOn, remindOn) == 0) return;
      await _clearCar(sale.customerId, sale.plate, kind, by: saleId);
      await _writeReminder(
        saleId,
        kind,
        remindOn,
        customerId: sale.customerId,
        plate: sale.plate,
        changedOn: dateOnly(sale.createdAt),
        sentAt: sentAt,
      );
    });
  }

  Future<int> addReminder(ReminderDraft draft) {
    return db.transaction(() async {
      final customerId = await _customerId(
        draft.customerId,
        draft.customerName,
        draft.phone,
      );
      final id = await db
          .into(db.reminders)
          .insert(
            RemindersCompanion.insert(
              customerId: customerId,
              plate: Value(draft.plate),
              kind: Value(draft.kind.name),
              changedOn: draft.changedOn,
              remindOn: draft.remindOn,
              sentAt: Value(draft.sentAt),
            ),
          );
      final replaced = [
        for (final row in await _liveOnCar(customerId, draft.plate, draft.kind))
          if (row.id != id && (!_blank(draft.plate) || _blank(row.plate)))
            row.id,
      ];
      if (replaced.isNotEmpty) {
        await (db.update(db.reminders)..where((row) => row.id.isIn(replaced)))
            .write(RemindersCompanion(replacedBy: Value(id)));
      }
      return id;
    });
  }

  Future<void> rescheduleReminder(int id, DateTime? remindOn, {String? phone}) {
    return db.transaction(() async {
      final stored = await (db.select(
        db.reminders,
      )..where((row) => row.id.equals(id))).getSingle();
      final typed = phone?.trim() ?? '';
      if (typed.isNotEmpty) await _setPhone(stored.customerId, typed);
      if (remindOn == null) return _deleteReminder(id);
      if (daysBetween(stored.remindOn, remindOn) == 0) return;
      await (db.update(db.reminders)..where((row) => row.id.equals(id))).write(
        RemindersCompanion(
          remindOn: Value(remindOn),
          sentAt: const Value(null),
        ),
      );
    });
  }

  Future<void> deleteReminder(int id) =>
      db.transaction(() => _deleteReminder(id));

  Future<void> _deleteReminder(int id) async {
    await (db.update(db.reminders)..where((row) => row.replacedBy.equals(id)))
        .write(const RemindersCompanion(replacedBy: Value(null)));
    await (db.delete(db.reminders)..where((row) => row.id.equals(id))).go();
  }

  Future<void> setSentAt(int id, DateTime? at) {
    return (db.update(db.reminders)..where((row) => row.id.equals(id))).write(
      RemindersCompanion(sentAt: Value(at)),
    );
  }

  Stream<List<Reminder>> watchReminders({required DateTime sentSince}) {
    final reminders = db.reminders;
    final sales = db.sales;
    final lines = db.saleLines;
    final query =
        db.select(reminders).join([
            innerJoin(
              db.customers,
              db.customers.id.equalsExp(reminders.customerId),
            ),
            leftOuterJoin(sales, sales.id.equalsExp(reminders.saleId)),
            leftOuterJoin(lines, lines.saleId.equalsExp(reminders.saleId)),
            leftOuterJoin(
              db.products,
              db.products.id.equalsExp(lines.productId),
            ),
          ])
          ..where(
            _live(reminders) &
                (reminders.sentAt.isNull() |
                    reminders.sentAt.isBiggerOrEqualValue(sentSince)) &
                sales.voidedAt.isNull(),
          )
          ..orderBy([
            OrderingTerm.asc(reminders.remindOn),
            OrderingTerm.asc(reminders.id),
            OrderingTerm.asc(lines.id),
          ]);
    return query.watch().map(_reminders);
  }

  List<Reminder> _reminders(List<TypedResult> rows) {
    final byReminder = <int, List<TypedResult>>{};
    for (final row in rows) {
      byReminder.putIfAbsent(row.readTable(db.reminders).id, () => []).add(row);
    }
    return [for (final group in byReminder.values) _reminder(group)];
  }

  Reminder _reminder(List<TypedResult> rows) {
    final first = rows.first;
    final reminder = first.readTable(db.reminders);
    final customer = first.readTable(db.customers);
    final phone = customer.phone;
    final kind = OilKind.values.byName(reminder.kind);
    final visit = visitOf([
      for (final row in rows)
        if (row.readTableOrNull(db.saleLines) case final line?)
          _invoiceLine(line, row.readTable(db.products)).oilLine,
    ], kind: kind);
    return Reminder(
      id: reminder.id,
      saleId: reminder.saleId,
      kind: kind,
      customerId: reminder.customerId,
      name: customer.name,
      phone: phone == null || phone.trim().isEmpty ? null : phone,
      plate: reminder.plate == '' ? null : reminder.plate,
      changedOn: reminder.changedOn,
      oilBrand: visit?.brand ?? '',
      oilGrade: visit?.grade ?? '',
      remindOn: reminder.remindOn,
      sentAt: reminder.sentAt,
    );
  }

  Expression<bool> _live($RemindersTable row) =>
      row.clearedBy.isNull() & row.replacedBy.isNull();

  Future<ReminderRow?> _liveReminder(int saleId, OilKind kind) =>
      (db.select(db.reminders)..where(
            (row) =>
                row.saleId.equals(saleId) &
                row.kind.equals(kind.name) &
                _live(row),
          ))
          .getSingleOrNull();

  bool _blank(String? plate) => SearchText.fold(plate ?? '').isEmpty;

  Future<List<ReminderRow>> _liveOnCar(
    int customerId,
    String? plate,
    OilKind kind,
  ) async => [
    for (final row
        in await (db.select(db.reminders)..where(
              (row) =>
                  row.customerId.equals(customerId) &
                  row.kind.equals(kind.name) &
                  _live(row),
            ))
            .get())
      if (sameCar(plate, row.plate)) row,
  ];

  Future<void> _clearCar(
    int customerId,
    String? plate,
    OilKind kind, {
    required int by,
  }) async {
    final ids = [
      for (final row in await _liveOnCar(customerId, plate, kind))
        if (row.saleId != by) row.id,
    ];
    if (ids.isEmpty) return;
    await (db.update(db.reminders)..where((row) => row.id.isIn(ids))).write(
      RemindersCompanion(clearedBy: Value(by)),
    );
  }

  Future<void> _writeReminder(
    int saleId,
    OilKind kind,
    DateTime remindOn, {
    required int customerId,
    required String? plate,
    required DateTime changedOn,
    DateTime? sentAt,
  }) {
    return db
        .into(db.reminders)
        .insert(
          RemindersCompanion.insert(
            saleId: Value(saleId),
            customerId: customerId,
            plate: Value(plate),
            kind: Value(kind.name),
            changedOn: changedOn,
            remindOn: remindOn,
            sentAt: Value(sentAt),
          ),
          onConflict: DoUpdate(
            (_) => RemindersCompanion(
              remindOn: Value(remindOn),
              sentAt: Value(sentAt),
              clearedBy: const Value(null),
              replacedBy: const Value(null),
            ),
            target: [db.reminders.saleId, db.reminders.kind],
          ),
        );
  }

  Future<VoidPreview> voidPreview(int id) async {
    final sales = db.sales;
    final lines = db.saleLines;
    final products = db.products;
    final allocations = db.paymentAllocations;
    final payments = db.payments;
    final usedOil =
        await (db.selectOnly(lines).join([
                innerJoin(
                  products,
                  products.id.equalsExp(lines.productId),
                  useColumns: false,
                ),
              ])
              ..addColumns([products.usedOil])
              ..where(lines.saleId.equals(id)))
            .map((row) => row.read(products.usedOil)!)
            .get();
    final live =
        await (db.selectOnly(allocations).join([
                innerJoin(
                  payments,
                  payments.id.equalsExp(allocations.paymentId),
                  useColumns: false,
                ),
              ])
              ..addColumns([allocations.paymentId, payments.source])
              ..where(
                allocations.saleId.equals(id) & payments.voidedAt.isNull(),
              ))
            .map(
              (row) => (
                id: row.read(allocations.paymentId)!,
                source: row.read(payments.source)!,
              ),
            )
            .get();
    final collections = [
      for (final payment in live)
        if (payment.source == 'collection') payment.id,
    ];
    final reopens = collections.isEmpty
        ? <int>[]
        : await (db.selectOnly(allocations, distinct: true).join([
                  innerJoin(
                    sales,
                    sales.id.equalsExp(allocations.saleId),
                    useColumns: false,
                  ),
                ])
                ..addColumns([allocations.saleId])
                ..where(
                  allocations.paymentId.isIn(collections) &
                      allocations.saleId.isNotValue(id) &
                      sales.voidedAt.isNull(),
                )
                ..orderBy([OrderingTerm.asc(allocations.saleId)]))
              .map((row) => row.read(allocations.saleId)!)
              .get();
    return VoidPreview(
      isOpening: usedOil.isEmpty,
      takesStock: usedOil.contains(false),
      hasDownPayment: live.any((payment) => payment.source == 'sale'),
      hasCollections: collections.isNotEmpty,
      reopens: reopens,
    );
  }

  Future<void> voidSale(int id) {
    return db.transaction(() async {
      final sale = await (db.select(
        db.sales,
      )..where((row) => row.id.equals(id))).getSingle();
      if (sale.voidedAt != null) return;
      final now = DateTime.now();
      await (db.update(db.sales)..where((row) => row.id.equals(id))).write(
        SalesCompanion(voidedAt: Value(now)),
      );
      final lines = await (db.select(
        db.saleLines,
      )..where((row) => row.saleId.equals(id))).get();
      for (final line in lines) {
        await _restoreStock(line);
      }
      final allocations = db.paymentAllocations;
      await (db.update(db.payments)..where(
            (row) =>
                row.voidedAt.isNull() &
                row.id.isInQuery(
                  db.selectOnly(allocations)
                    ..addColumns([allocations.paymentId])
                    ..where(allocations.saleId.equals(id)),
                ),
          ))
          .write(PaymentsCompanion(voidedAt: Value(now)));
      await (db.update(db.reminders)..where((row) => row.clearedBy.equals(id)))
          .write(const RemindersCompanion(clearedBy: Value(null)));
    });
  }

  Future<void> _restoreStock(SaleLineRow line) => _moveStock(
    line.productId,
    (stock, _) => stockRestored(
      stock,
      unit: LineUnit.values.byName(line.unit),
      qty: line.qty,
    ),
  );

  Future<int> addExpense(ExpenseDraft draft) {
    return db
        .into(db.expenses)
        .insert(
          ExpensesCompanion.insert(
            spentAt: draft.spentAt,
            amount: draft.amount.piasters,
            title: Value(draft.title),
          ),
        );
  }

  Future<void> updateExpense(int id, ExpenseDraft draft) {
    return (db.update(db.expenses)..where((row) => row.id.equals(id))).write(
      ExpensesCompanion(
        spentAt: Value(draft.spentAt),
        amount: Value(draft.amount.piasters),
        title: Value(draft.title),
      ),
    );
  }

  Future<void> deleteExpense(int id) {
    return (db.delete(db.expenses)..where((row) => row.id.equals(id))).go();
  }

  Future<int> addOpeningDebt(OpeningDebtDraft draft) {
    return db.transaction(() async {
      final customerId = await _customerId(
        draft.customerId,
        draft.customerName,
        draft.phone,
      );
      await db
          .into(db.sales)
          .insert(
            SalesCompanion.insert(
              customerId: customerId,
              createdAt: draft.owedSince,
              total: draft.amount.piasters,
              isDebt: true,
              plate: Value(draft.plate ?? ''),
            ),
          );
      return customerId;
    });
  }

  Future<int> _customerId(int? id, String name, String? phone) async {
    final savedPhone = phone != null && phone.isNotEmpty ? phone : null;
    if (id == null) {
      return db
          .into(db.customers)
          .insert(
            CustomersCompanion.insert(name: name, phone: Value(savedPhone)),
          );
    }
    if (savedPhone != null) await _setPhone(id, savedPhone);
    return id;
  }

  Future<void> _setPhone(int id, String phone) =>
      (db.update(db.customers)..where((row) => row.id.equals(id))).write(
        CustomersCompanion(phone: Value(phone)),
      );

  Future<void> _takeStock(SaleLine line) => _moveStock(
    line.product.id,
    (stock, sizeMl) =>
        stockAfter(stock, sizeMl: sizeMl, unit: line.unit, qty: line.qty),
  );

  Future<void> _moveStock(
    int productId,
    StockLevel Function(StockLevel stock, int sizeMl) next,
  ) async {
    final product = await (db.select(
      db.products,
    )..where((row) => row.id.equals(productId))).getSingle();
    if (product.usedOil) return;
    final stock = next((
      sealedQty: product.sealedQty,
      looseMl: product.looseMl,
    ), product.sizeMl);
    await (db.update(
      db.products,
    )..where((row) => row.id.equals(productId))).write(
      ProductsCompanion(
        sealedQty: Value(stock.sealedQty),
        looseMl: Value(stock.looseMl),
      ),
    );
  }

  (JoinedSelectStatement, Expression<int>) _periodSales(
    DateTime start,
    DateTime end,
  ) {
    final sales = db.sales;
    final lines = db.saleLines;
    final paid = _paid();
    final query =
        db.select(sales).join([
            innerJoin(
              db.customers,
              db.customers.id.equalsExp(sales.customerId),
            ),
            innerJoin(lines, lines.saleId.equalsExp(sales.id)),
          ])
          ..addColumns([paid])
          ..where(
            _between(sales.createdAt, start, end) & sales.voidedAt.isNull(),
          )
          ..orderBy([
            OrderingTerm.desc(sales.createdAt),
            OrderingTerm.desc(sales.id),
            OrderingTerm.asc(lines.id),
          ]);
    return (query, paid);
  }

  List<CostedSale> _costed(List<TypedResult> rows, Expression<int> paid) {
    final sales = <int, CostedSale>{};
    for (final row in rows) {
      final sale = row.readTable(db.sales);
      final line = row.readTable(db.saleLines);
      final cost = LineUnit.values
          .byName(line.unit)
          .times(Money(line.costSnapshot), line.qty);
      sales[sale.id] = CostedSale(
        id: sale.id,
        createdAt: sale.createdAt,
        customerName: row.readTable(db.customers).name,
        isDebt: sale.isDebt,
        total: Money(sale.total),
        paid: Money(row.read(paid) ?? 0),
        cost: (sales[sale.id]?.cost ?? Money.zero) + cost,
      );
    }
    return sales.values.toList();
  }

  Selectable<Expense> _periodExpenses(DateTime start, DateTime end) {
    final query = db.select(db.expenses)
      ..where((row) => _between(row.spentAt, start, end))
      ..orderBy([
        (row) => OrderingTerm.desc(row.spentAt),
        (row) => OrderingTerm.desc(row.id),
      ]);
    return query.map(
      (row) => Expense(
        id: row.id,
        spentAt: row.spentAt,
        amount: Money(row.amount),
        title: row.title,
      ),
    );
  }

  Expression<int> _paid() {
    final allocations = db.paymentAllocations;
    final payments = db.payments;
    return subqueryExpression<int>(
      db.selectOnly(allocations).join([
          innerJoin(
            payments,
            payments.id.equalsExp(allocations.paymentId) &
                payments.voidedAt.isNull(),
            useColumns: false,
          ),
        ])
        ..addColumns([allocations.amount.sum()])
        ..where(allocations.saleId.equalsExp(db.sales.id)),
    );
  }

  Expression<bool> _onDay(Expression<DateTime> column, DateTime day) =>
      _between(
        column,
        DateTime(day.year, day.month, day.day),
        DateTime(day.year, day.month, day.day + 1),
      );

  Expression<bool> _inMonth(Expression<DateTime> column, DateTime month) =>
      _between(
        column,
        DateTime(month.year, month.month),
        DateTime(month.year, month.month + 1),
      );

  Expression<bool> _between(
    Expression<DateTime> column,
    DateTime start,
    DateTime end,
  ) => column.isBiggerOrEqualValue(start) & column.isSmallerThanValue(end);
}
