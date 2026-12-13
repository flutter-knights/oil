import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/features/suppliers/model/supplier_payment.dart';
import 'package:oil/features/suppliers/view/widgets/supplier_text.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/suppliers.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));
  final today = DateTime(2026, 12, 13);

  setUpAll(() async {
    await initializeDateFormatting();
  });

  test('the year shows only off this year, and always with withYear', () {
    expect(supplierDay(DateTime(2026, 9, 10), 'ar', today: today), '10 سبتمبر');
    expect(
      supplierDay(DateTime(2025, 12, 10), 'ar', today: today),
      '10 ديسمبر 2025',
    );
    expect(
      supplierDay(DateTime(2026, 9, 10), 'ar', today: today, withYear: true),
      '10 سبتمبر 2026',
    );
    expect(
      supplierDay(DateTime(2026, 9, 10), 'en', today: today),
      '10 September',
    );
  });

  test(
    'an opening balance is named «المديونية القديمة», an invoice by its day',
    () {
      expect(
        supplierInvoiceName(
          ar,
          'ar',
          day: DateTime(2026, 9, 1),
          isOpening: true,
          today: today,
        ),
        'المديونية القديمة',
      );
      expect(
        supplierInvoiceName(
          ar,
          'ar',
          day: DateTime(2026, 9, 10),
          isOpening: false,
          today: today,
        ),
        'فاتورة 10 سبتمبر',
      );
      expect(
        supplierInvoiceName(
          en,
          'en',
          day: DateTime(2025, 9, 10),
          isOpening: false,
          today: today,
        ),
        '10 September 2025 invoice',
      );
    },
  );

  test(
    'one share reads «على فاتورة 10 سبتمبر», an opening one «على المديونية القديمة»',
    () {
      final invoice = sampleSupplierPayment(
        shares: [
          SupplierShare(
            invoiceId: 2,
            invoiceAt: DateTime(2026, 9, 10, 10),
            amount: sampleSupplierPayment().amount,
          ),
        ],
      );
      final opening = sampleSupplierPayment(
        shares: [
          SupplierShare(
            invoiceId: 1,
            invoiceAt: DateTime(2026, 9, 1),
            isOpening: true,
            amount: sampleSupplierPayment().amount,
          ),
        ],
      );

      expect(
        supplierSharesLine(ar, 'ar', invoice, today: today),
        'على فاتورة 10 سبتمبر',
      );
      expect(
        supplierSharesLine(ar, 'ar', opening, today: today),
        'على المديونية القديمة',
      );
      expect(
        supplierSharesLine(en, 'en', invoice, today: today),
        'On the 10 September invoice',
      );
      expect(
        supplierSharesLine(en, 'en', opening, today: today),
        'On the old debt',
      );
    },
  );

  test('two shares read as two lines', () {
    expect(
      supplierSharesLine(ar, 'ar', sampleSupplierPayment(), today: today),
      '18,000 على المديونية القديمة\n7,000 على فاتورة 10 سبتمبر',
    );
    expect(
      supplierSharesLine(en, 'en', sampleSupplierPayment(), today: today),
      '18,000 on the old debt\n7,000 on the 10 September invoice',
    );
  });
}
