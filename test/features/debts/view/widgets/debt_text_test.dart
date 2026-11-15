import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/allocation.dart';
import 'package:oil/features/debts/view/widgets/debt_text.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/debts.dart';
import '../../../../support/sales.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  setUpAll(() async {
    await initializeDateFormatting();
  });

  group('StatementText', () {
    test('the debtor subtitle isolates the phone before the open count', () {
      final one = sampleStatement(open: [sampleDebtInvoice()]);

      expect(one.debtorSubtitle(ar), '\u206801012345678\u2069 · فاتورة واحدة');
      expect(one.debtorSubtitle(en), '\u206801012345678\u2069 · 1 invoice');
      expect(
        sampleStatement().debtorSubtitle(ar),
        '\u206801012345678\u2069 · فاتورتين',
      );
    });

    test('a debtor without a phone shows the count alone', () {
      final noPhone = sampleStatement(
        customer: sampleCustomer(id: 3, name: 'محمد فتحي'),
      );

      expect(noPhone.debtorSubtitle(ar), 'فاتورتين');
      expect(noPhone.debtorSubtitle(en), '2 invoices');
    });

    test(
      'the last payment reads its relative day, and is null without one',
      () {
        expect(
          sampleStatement().lastPaymentText(ar, 'ar', sampleToday),
          'آخر دفعة 15 سبتمبر',
        );
        expect(
          sampleStatement().lastPaymentText(en, 'en', sampleToday),
          'Last payment: 15 September',
        );
        expect(
          sampleStatement(
            payments: [
              samplePayment(id: 9, createdAt: DateTime(2026, 9, 25, 9, 30)),
              samplePayment(),
            ],
          ).lastPaymentText(ar, 'ar', sampleToday),
          'آخر دفعة النهارده',
        );
        expect(
          sampleStatement(
            payments: [samplePayment(createdAt: DateTime(2026, 9, 24, 18))],
          ).lastPaymentText(en, 'en', sampleToday),
          'Last payment: Yesterday',
        );
        expect(
          sampleStatement(payments: []).lastPaymentText(ar, 'ar', sampleToday),
          isNull,
        );
      },
    );

    test(
      'the payment sheet subtitle isolates the name before what is owed',
      () {
        expect(
          sampleStatement().recordSubtitle(ar),
          '\u2068أحمد سعيد\u2069 · عليه 1,300 ج.م',
        );
        expect(
          sampleStatement().recordSubtitle(en),
          '\u2068أحمد سعيد\u2069 · owes 1,300 EGP',
        );
      },
    );

    test('the WhatsApp caption greets, names the shop and says what is owed', () {
      String owing(String amount) =>
          'أهلًا يا \u2068أحمد سعيد\u2069، ده كشف حسابك عند \u2068زيوت التحرير\u2069. '
          'المتبقي عليك $amount ج.م';

      expect(
        sampleStatement().whatsappMessage(ar, 'زيوت التحرير'),
        owing('1,300'),
      );
      expect(
        sampleStatement(
          open: [
            sampleDebtInvoice(total: const Money(130050), paid: Money.zero),
          ],
        ).whatsappMessage(ar, 'زيوت التحرير'),
        owing('1,300.50'),
      );
    });

    test(
      'the WhatsApp caption at a zero balance says the account is settled',
      () {
        expect(
          sampleStatement(
            open: const [],
            paidOff: [sampleDebtInvoice()],
            payments: const [],
          ).whatsappMessage(ar, 'زيوت التحرير'),
          'أهلًا يا \u2068أحمد سعيد\u2069، ده كشف حسابك عند \u2068زيوت التحرير\u2069. حسابك خالص',
        );
      },
    );
  });

  group('DebtInvoiceText', () {
    test('the footer reads the latest payment, or that there is none', () {
      final paid = sampleStatement().open.first;

      expect(paid.footer(ar, 'ar', sampleToday), 'دفعة 200 ج.م · 15 سبتمبر');
      expect(paid.footer(en, 'en', sampleToday), 'Paid 200 EGP · 15 September');
      expect(
        sampleDebtInvoice(
          id: 1057,
          total: const Money.pounds(1000),
          paid: const Money.pounds(700),
          latest: (
            amount: const Money.pounds(700),
            paidAt: DateTime(2026, 9, 25, 12),
          ),
        ).footer(ar, 'ar', sampleToday),
        'دفعة 700 ج.م · النهارده',
      );
      expect(
        sampleDebtInvoice(paid: Money.zero).footer(ar, 'ar', sampleToday),
        'لسه مفيش دفعات',
      );
      expect(
        sampleDebtInvoice(paid: Money.zero).footer(en, 'en', sampleToday),
        'No payments yet',
      );
    });

    test('a paid-off row reads the full date and the isolated plate', () {
      final paidOff = sampleDebtInvoice(paid: const Money.pounds(500));

      expect(
        paidOff.paidOffSubtitle(ar, 'ar'),
        '12 سبتمبر 2026 · لوحة \u2068س ب ع 2190\u2069',
      );
      expect(
        paidOff.paidOffSubtitle(en, 'en'),
        '12 September 2026 · Plate \u2068س ب ع 2190\u2069',
      );
    });

    test('a paid-off old debt reads as one instead of a blank plate', () {
      final paidOff = sampleDebtInvoice(
        plate: '',
        isOpening: true,
        paid: const Money.pounds(500),
      );

      expect(
        paidOff.paidOffSubtitle(ar, 'ar'),
        '12 سبتمبر 2026 · مديونية قديمة',
      );
    });

    test('a paid-off old debt keeps its plate after the mark', () {
      final paidOff = sampleDebtInvoice(
        isOpening: true,
        paid: const Money.pounds(500),
      );

      expect(
        paidOff.paidOffSubtitle(ar, 'ar'),
        '12 سبتمبر 2026 · مديونية قديمة · لوحة \u2068س ب ع 2190\u2069',
      );
    });

    test('an old debt\'s chip names it and its year', () {
      final old = sampleDebtInvoice(
        isOpening: true,
        createdAt: DateTime(2025, 9, 20),
        paid: Money.zero,
      );

      expect(
        old.allocationSubtitle(ar, 'ar', sampleToday),
        'مديونية قديمة · 20 سبتمبر 2025 · متبقي 500',
      );
    });

    test('a preview row reads the sale day and what it owes before paying', () {
      final [older, newer] = sampleStatement().open;

      expect(
        older.allocationSubtitle(ar, 'ar', sampleToday),
        '12 سبتمبر · متبقي 300',
      );
      expect(
        older.allocationSubtitle(en, 'en', sampleToday),
        '12 September · 300 due',
      );
      expect(
        newer.allocationSubtitle(ar, 'ar', sampleToday),
        '20 سبتمبر · متبقي 1,000',
      );
      expect(
        sampleDebtInvoice(
          createdAt: DateTime(2026, 9, 24, 16),
        ).allocationSubtitle(ar, 'ar', sampleToday),
        'امبارح · متبقي 300',
      );
    });
  });

  group('PaymentText', () {
    final split = samplePayment(
      id: 8,
      createdAt: DateTime(2026, 9, 25, 12),
      amount: const Money.pounds(1000),
      allocations: const [
        Allocation(saleId: 1042, amount: Money.pounds(300)),
        Allocation(saleId: 1057, amount: Money.pounds(700)),
      ],
    );

    test('the title reads the amount and the relative day', () {
      expect(split.title(ar, 'ar', sampleToday), '1,000 ج.م · النهارده');
      expect(split.title(en, 'en', sampleToday), '1,000 EGP · Today');
      expect(
        samplePayment().title(ar, 'ar', sampleToday),
        '200 ج.م · 15 سبتمبر',
      );
    });

    test('a split lists every invoice it reached, without #', () {
      expect(split.allocationsLine(ar), '300 على 1042 · 700 على 1057');
      expect(split.allocationsLine(en), '300 to 1042 · 700 to 1057');
    });

    test('a payment to one invoice names only the invoice', () {
      expect(samplePayment().allocationsLine(ar), 'على 1042');
      expect(samplePayment().allocationsLine(en), 'To 1042');
      expect(
        samplePayment(
          allocations: const [
            Allocation(saleId: 10042, amount: Money.pounds(200)),
          ],
        ).allocationsLine(ar),
        'على 10042',
      );
    });
  });

  group('collectionMessage', () {
    test('a payment that closes nothing reads the amount alone', () {
      expect(
        collectionMessage(ar, const Money.pounds(200), const []),
        'اتسجلت دفعة 200 ج.م',
      );
      expect(
        collectionMessage(en, const Money.pounds(200), const []),
        'Payment of 200 EGP recorded',
      );
    });

    test('one closed invoice is named by its number', () {
      expect(
        collectionMessage(ar, const Money.pounds(300), const [1042]),
        'اتسجلت دفعة 300 ج.م · فاتورة 1042 اتقفلت',
      );
      expect(
        collectionMessage(en, const Money.pounds(300), const [1042]),
        'Payment of 300 EGP recorded · invoice 1042 closed',
      );
    });

    test('several closed invoices take the Arabic plural forms', () {
      String closed(int count) => collectionMessage(
        ar,
        const Money.pounds(1300),
        List.generate(count, (index) => 1042 + index),
      );

      expect(closed(2), 'اتسجلت دفعة 1,300 ج.م · فاتورتين اتقفلوا');
      expect(closed(3), 'اتسجلت دفعة 1,300 ج.م · 3 فواتير اتقفلت');
      expect(closed(11), 'اتسجلت دفعة 1,300 ج.م · 11 فاتورة اتقفلت');
      expect(
        collectionMessage(en, const Money.pounds(1300), const [1042, 1057]),
        'Payment of 1,300 EGP recorded · 2 invoices closed',
      );
    });
  });
}
