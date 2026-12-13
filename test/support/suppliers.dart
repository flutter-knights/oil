import 'package:mocktail/mocktail.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/suppliers/data/suppliers_repository.dart';
import 'package:oil/features/suppliers/model/supplier.dart';
import 'package:oil/features/suppliers/model/supplier_account.dart';
import 'package:oil/features/suppliers/model/supplier_invoice.dart';
import 'package:oil/features/suppliers/model/supplier_payment.dart';

final supplierToday = DateTime(2026, 12, 13);

Supplier sampleSupplier({
  int id = 3,
  String name = 'شركة النيل لتوزيع الزيوت',
  String? phone = '01001234567',
}) => Supplier(id: id, name: name, phone: phone);

SupplierInvoice sampleSupplierInvoice({
  int id = 2,
  DateTime? createdAt,
  Money total = const Money.pounds(32000),
  Money paid = const Money.pounds(7000),
  bool isOpening = false,
}) => SupplierInvoice(
  id: id,
  createdAt: createdAt ?? DateTime(2026, 9, 10, 10),
  total: total,
  paid: paid,
  isOpening: isOpening,
);

SupplierPayment sampleSupplierPayment({
  int id = 5,
  DateTime? createdAt,
  Money amount = const Money.pounds(25000),
  List<SupplierShare>? shares,
  bool withInvoice = false,
  bool isVoided = false,
}) => SupplierPayment(
  id: id,
  createdAt: createdAt ?? DateTime(2026, 9, 20, 11),
  amount: amount,
  shares:
      shares ??
      [
        SupplierShare(
          invoiceId: 1,
          invoiceAt: DateTime(2026, 9, 1),
          isOpening: true,
          amount: const Money.pounds(18000),
        ),
        SupplierShare(
          invoiceId: 2,
          invoiceAt: DateTime(2026, 9, 10, 10),
          amount: const Money.pounds(7000),
        ),
      ],
  withInvoice: withInvoice,
  isVoided: isVoided,
);

SupplierAccount sampleSupplierAccount({
  Supplier? supplier,
  List<SupplierInvoice>? open,
  List<SupplierInvoice> paidOff = const [],
  List<SupplierPayment>? payments,
}) => SupplierAccount(
  supplier: supplier ?? sampleSupplier(),
  open:
      open ??
      [
        sampleSupplierInvoice(
          id: 1,
          createdAt: DateTime(2026, 9, 1),
          total: const Money.pounds(25000),
          paid: const Money.pounds(18000),
          isOpening: true,
        ),
        sampleSupplierInvoice(),
      ],
  paidOff: paidOff,
  payments: payments ?? [sampleSupplierPayment()],
);

final paidOffOpening = sampleSupplierAccount(
  open: [sampleSupplierInvoice()],
  paidOff: [
    sampleSupplierInvoice(
      id: 1,
      createdAt: DateTime(2026, 9, 1),
      isOpening: true,
      total: const Money.pounds(18000),
      paid: const Money.pounds(18000),
    ),
  ],
);

class MockSuppliersRepository extends Mock implements SuppliersRepository {}
