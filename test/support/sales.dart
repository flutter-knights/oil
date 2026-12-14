import 'package:dartz/dartz.dart';
import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter_test/flutter_test.dart' show expect, isNull;
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/day_clock.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/costed_sale.dart';
import 'package:oil/features/sales/model/customer.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/invoice.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/reminder.dart';
import 'package:oil/features/sales/model/reminder_draft.dart';
import 'package:oil/features/sales/model/sale_draft.dart';
import 'package:oil/features/sales/model/sale_line.dart';
import 'package:oil/features/sales/model/sale_summary.dart';

import 'products.dart';

Customer sampleCustomer({
  int id = 1,
  String name = 'محمد فتحي',
  String? phone,
  List<String> plates = const [],
}) => Customer(id: id, name: name, phone: phone, plates: plates);

SaleLine sampleLine({
  Product? product,
  LineUnit unit = LineUnit.whole,
  int qty = 2,
  Money? listPrice,
  Money? unitPrice,
}) {
  final item = product ?? sampleProduct();
  final price = unit == LineUnit.whole ? item.wholePrice : item.literPrice;
  final list = listPrice ?? price!;
  return SaleLine(
    product: item,
    unit: unit,
    qty: qty,
    listPrice: list,
    unitPrice: unitPrice ?? list,
  );
}

SaleDraft sampleSaleDraft({
  int? customerId,
  String customerName = 'محمد فتحي',
  String? phone,
  bool isDebt = false,
  String? plate,
  Money paidNow = Money.zero,
  List<SaleLine>? lines,
  DateTime? soldAt,
  DateTime? remindOn,
  DateTime? gearboxOn,
}) => SaleDraft(
  customerId: customerId,
  customerName: customerName,
  phone: phone,
  isDebt: isDebt,
  plate: plate,
  paidNow: paidNow,
  lines: lines ?? [sampleLine()],
  soldAt: soldAt,
  remindOn: {OilKind.engine: ?remindOn, OilKind.gearbox: ?gearboxOn},
);

SaleSummary sampleSummary({
  int id = 1065,
  String customerName = 'محمد فتحي',
  DateTime? createdAt,
  Money total = const Money.pounds(3090),
  bool isDebt = false,
  String? plate,
  Money paid = Money.zero,
  int lineCount = 2,
  bool isVoided = false,
}) => SaleSummary(
  id: id,
  customerName: customerName,
  createdAt: createdAt ?? DateTime(2026, 9, 25, 15, 40),
  total: total,
  isDebt: isDebt,
  plate: plate,
  paid: paid,
  lineCount: lineCount,
  isVoided: isVoided,
);

CostedSale sampleCostedSale({
  int id = 1,
  DateTime? createdAt,
  String customerName = 'محمد',
  bool isDebt = false,
  Money total = const Money.pounds(400),
  Money paid = Money.zero,
  Money cost = const Money.pounds(300),
}) => CostedSale(
  id: id,
  createdAt: createdAt ?? DateTime(2026, 9, 25, 10),
  customerName: customerName,
  isDebt: isDebt,
  total: total,
  paid: paid,
  cost: cost,
);

Expense sampleExpense({
  int id = 1,
  DateTime? spentAt,
  Money amount = const Money.pounds(50),
  String? title = 'شاي وقهوة',
}) => Expense(
  id: id,
  spentAt: spentAt ?? DateTime(2026, 9, 25, 11, 20),
  amount: amount,
  title: title,
);

InvoiceLine sampleInvoiceLine({
  int productId = 1,
  String? name = 'Mobil Super 5W-30',
  String brand = 'Mobil',
  String grade = '5W-30',
  int sizeMl = 4000,
  LineUnit unit = LineUnit.whole,
  int qty = 2,
  Money unitPrice = const Money.pounds(900),
}) => InvoiceLine(
  productId: productId,
  name: name,
  brand: brand,
  grade: grade,
  sizeMl: sizeMl,
  unit: unit,
  qty: qty,
  unitPrice: unitPrice,
);

Invoice sampleInvoice({
  int id = 1065,
  int customerId = 1,
  DateTime? createdAt,
  String customerName = 'محمد فتحي',
  String? customerPhone,
  String? plate = 'ن ص ق 7310',
  bool isDebt = true,
  Money total = const Money.pounds(3090),
  Money paid = const Money.pounds(1000),
  List<InvoiceLine>? lines,
  bool isVoided = false,
  Money owed = Money.zero,
  DateTime? remindOn,
  DateTime? sentAt,
  Map<OilKind, ReminderDates>? reminders,
}) => Invoice(
  id: id,
  customerId: customerId,
  createdAt: createdAt ?? DateTime(2026, 9, 25, 15, 40),
  customerName: customerName,
  customerPhone: customerPhone,
  plate: plate,
  isDebt: isDebt,
  total: total,
  paid: paid,
  isVoided: isVoided,
  owed: owed,
  reminders:
      reminders ??
      {
        if (remindOn != null)
          OilKind.engine: (remindOn: remindOn, sentAt: sentAt),
      },
  lines:
      lines ??
      [
        sampleInvoiceLine(),
        sampleInvoiceLine(
          productId: 2,
          name: null,
          brand: 'Castrol',
          grade: 'GTX 20W-50',
          unit: LineUnit.liter,
          qty: 6000,
          unitPrice: const Money.pounds(215),
        ),
      ],
);

Reminder sampleReminder({
  int id = 1,
  int? saleId = 1078,
  OilKind kind = OilKind.engine,
  int customerId = 1,
  String name = 'أحمد سعيد',
  String? phone,
  String? plate = 'ق ط ر 1234',
  DateTime? changedOn,
  String oilBrand = 'Castrol',
  String oilGrade = '10W-40',
  DateTime? remindOn,
  DateTime? sentAt,
}) => Reminder(
  id: id,
  saleId: saleId,
  kind: kind,
  customerId: customerId,
  name: name,
  phone: phone,
  plate: plate,
  changedOn: changedOn ?? DateTime(2026, 3, 10),
  oilBrand: oilBrand,
  oilGrade: oilGrade,
  remindOn: remindOn ?? DateTime(2026, 7, 10),
  sentAt: sentAt,
);

ReminderDraft sampleReminderDraft({
  int? customerId = 1,
  String customerName = 'أحمد سعيد',
  String? phone,
  String? plate = 'ق ط ر 1234',
  OilKind kind = OilKind.engine,
  DateTime? changedOn,
  DateTime? remindOn,
}) => ReminderDraft(
  customerId: customerId,
  customerName: customerName,
  phone: phone,
  plate: plate,
  kind: kind,
  changedOn: changedOn ?? DateTime(2026, 3, 10),
  remindOn: remindOn ?? DateTime(2026, 7, 10),
);

ReminderTarget sampleReminderTarget({
  int? saleId = 1078,
  int? reminderId,
  OilKind kind = OilKind.engine,
  String oilGrade = '10W-40',
  DateTime? remindOn,
  bool hasPhone = true,
}) => ReminderTarget(
  saleId: saleId,
  reminderId: reminderId,
  kind: kind,
  customerId: 7,
  changedOn: DateTime(2026, 3, 10),
  oilGrade: oilGrade,
  remindOn: remindOn,
  hasPhone: hasPhone,
);

class MockSalesRepository extends Mock implements SalesRepository {}

void stubReminderWrites(
  MockSalesRepository repository, [
  Either<Failure, Unit> result = const Right(unit),
]) {
  when(
    () => repository.setReminder(
      any(),
      any(),
      any(),
      phone: any(named: 'phone'),
      sentAt: any(named: 'sentAt'),
    ),
  ).thenAnswer((_) async => result);
  when(
    () => repository.setSentAt(any(), any()),
  ).thenAnswer((_) async => result);
  when(() => repository.deleteReminder(any())).thenAnswer((_) async => result);
  when(
    () =>
        repository.rescheduleReminder(any(), any(), phone: any(named: 'phone')),
  ).thenAnswer((_) async => result);
  when(
    () => repository.addReminder(any()),
  ).thenAnswer((_) async => result.map((_) => 1));
}

Future<void> markSaleVoided(AppDatabase db, int id) =>
    (db.update(db.sales)..where((row) => row.id.equals(id))).write(
      SalesCompanion(voidedAt: Value(DateTime(2026, 10, 20))),
    );

Future<void> markPaymentVoided(AppDatabase db, int id) =>
    (db.update(db.payments)..where((row) => row.id.equals(id))).write(
      PaymentsCompanion(voidedAt: Value(DateTime(2026, 10, 20))),
    );

Future<int> insertPayment(
  AppDatabase db,
  int customerId,
  DateTime createdAt,
  Map<int, int> poundsBySale, {
  int? id,
  bool atSale = false,
}) {
  final pounds = poundsBySale.values.fold(0, (sum, each) => sum + each);
  return db.transaction(() async {
    final paymentId = await db
        .into(db.payments)
        .insert(
          PaymentsCompanion.insert(
            id: Value.absentIfNull(id),
            customerId: customerId,
            amount: pounds * 100,
            createdAt: createdAt,
            source: atSale ? 'sale' : 'collection',
          ),
        );
    for (final MapEntry(key: saleId, value: share) in poundsBySale.entries) {
      await db
          .into(db.paymentAllocations)
          .insert(
            PaymentAllocationsCompanion.insert(
              paymentId: paymentId,
              saleId: saleId,
              amount: share * 100,
            ),
          );
    }
    return paymentId;
  });
}

Future<void> expectSchemaTwoReminders(AppDatabase db) async {
  final reminders = await (db.select(
    db.reminders,
  )..orderBy([(row) => OrderingTerm.asc(row.id)])).get();
  expect(reminders.map((row) => row.id), [1, 2, 3, 4, 5]);
  final [live, sent, cleared, gear, both] = reminders;
  expect(live.saleId, 2);
  expect(live.customerId, 1);
  expect(live.plate, 'ن ص ق 7310');
  expect(live.kind, 'engine');
  expect(live.sentAt, isNull);
  expect(live.clearedBy, isNull);
  expect(live.replacedBy, isNull);
  expect(live.remindOn, DateTime.fromMillisecondsSinceEpoch(1803074400000));
  expect(sent.saleId, 3);
  expect(sent.customerId, 2);
  expect(sent.plate, isNull);
  expect(sent.sentAt, DateTime.fromMillisecondsSinceEpoch(1796727600000));
  expect(cleared.saleId, 1);
  expect(cleared.plate, 'ق ط ر 1234');
  expect(cleared.clearedBy, 4);
  expect(cleared.kind, 'engine');
  expect(sent.kind, 'engine');
  expect(gear.saleId, 5);
  expect(gear.kind, 'gearbox');
  expect(gear.plate, 'ب ط 123');
  expect(both.saleId, 6);
  expect(both.kind, 'engine');
  final sales = {
    for (final sale in await db.select(db.sales).get()) sale.id: sale,
  };
  for (final reminder in reminders) {
    expect(reminder.changedOn, dateOnly(sales[reminder.saleId]!.createdAt));
  }
}
