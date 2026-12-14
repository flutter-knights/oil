import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/sales/model/invoice.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/stock.dart';
import 'package:oil/features/sales/view/widgets/sale_text.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/products.dart';
import '../../../../support/sales.dart';

final _today = DateTime(2026, 9, 25, 16, 30);

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  setUpAll(() async {
    await initializeDateFormatting();
  });

  final cash = sampleSummary(
    id: 1064,
    total: const Money.pounds(950),
    lineCount: 1,
  );
  final debt = sampleSummary(id: 1062, isDebt: true, plate: 'ن ص ق 7310');
  final partial = sampleSummary(
    isDebt: true,
    plate: 'ن ص ق 7310',
    paid: const Money.pounds(1000),
  );

  final paidOff = sampleSummary(
    isDebt: true,
    plate: 'ن ص ق 7310',
    paid: const Money.pounds(3090),
  );
  final voided = sampleSummary(
    isDebt: true,
    plate: 'ن ص ق 7310',
    isVoided: true,
  );
  final sales = [cash, debt, partial, paidOff, voided];

  test('the badge follows how the invoice was paid', () {
    expect(
      [for (final sale in sales) sale.badge],
      [
        SaleBadge.cash,
        SaleBadge.debt,
        SaleBadge.partial,
        SaleBadge.paidOff,
        SaleBadge.voided,
      ],
    );
    expect(
      [for (final sale in sales) sale.badgeLabel(ar)],
      ['كاش', 'آجل', 'آجل جزئي', 'خالصة', 'ملغاة'],
    );
    expect(
      [for (final sale in sales) sale.badgeLabel(en)],
      ['Cash', 'Deferred', 'Part paid', 'Paid off', 'Voided'],
    );
  });

  test('the subtitle carries the invoice number without # and the time', () {
    expect(partial.subtitle(ar, 'ar'), 'فاتورة 1065 · 3:40 م');
    expect(partial.subtitle(en, 'en'), 'Invoice 1065 · 3:40 PM');
    expect(
      sampleSummary(
        createdAt: DateTime(2026, 9, 25, 11, 10),
      ).subtitle(ar, 'ar'),
      'فاتورة 1065 · 11:10 ص',
    );
  });

  test('only a part-paid invoice has a paid line', () {
    expect(partial.paidLine(ar), 'مدفوع 1,000 · باقي 2,090');
    expect(partial.paidLine(en), 'Paid 1,000 · 2,090 left');
    expect(cash.paidLine(ar), isNull);
    expect(debt.paidLine(ar), isNull);
    expect(paidOff.paidLine(ar), isNull);
  });

  test('the line count takes the Arabic plural forms', () {
    String lines(int count) => sampleSummary(lineCount: count).linesLabel(ar);

    expect(lines(1), 'صنف واحد');
    expect(lines(2), 'صنفين');
    expect(lines(3), '3 أصناف');
    expect(lines(11), '11 صنف');
    expect(sampleSummary(lineCount: 1).linesLabel(en), '1 item');
    expect(sampleSummary().linesLabel(en), '2 items');
  });

  group('SaleLineText', () {
    final ar = lookupAppLocalizations(AppLocales.arabic);
    final en = lookupAppLocalizations(AppLocales.english);

    test('a container line keeps its digit before the price', () {
      final line = sampleLine(unitPrice: const Money.pounds(900));

      expect(line.quantityText(ar), '2 جركن × 900');
      expect(line.quantityText(en), '2 jerrycans × 900');
      expect(sampleLine(qty: 1).quantityText(ar), '1 جركن × 950');
      expect(sampleLine(qty: 3).quantityText(ar), '3 جراكن × 950');
    });

    test('a product of 1 L or less counts bottles', () {
      final line = sampleLine(
        product: sampleProduct(sizeMl: 1000),
        unitPrice: const Money.pounds(120),
      );

      expect(line.quantityText(ar), '2 عبوة × 120');
      expect(line.quantityText(en), '2 bottles × 120');
    });

    test('a piece line counts pieces', () {
      final line = sampleLine(product: samplePiece());

      expect(line.quantityText(ar), '2 قطعة × 150');
      expect(line.quantityText(en), '2 pieces × 150');
    });

    test('a litre line reads in loose litres', () {
      final line = sampleLine(
        unit: LineUnit.liter,
        qty: 6000,
        listPrice: const Money.pounds(215),
      );

      expect(line.quantityText(ar), '6 لتر سايب × 215');
      expect(line.quantityText(en), '6 L loose × 215');
    });
  });

  group('shortage texts', () {
    final ar = lookupAppLocalizations(AppLocales.arabic);
    final en = lookupAppLocalizations(AppLocales.english);

    test('a piece shortage counts pieces', () {
      final shortage = Shortage(
        line: sampleLine(product: samplePiece(sealedQty: 1)),
        requested: 2,
        available: 1,
        after: -1,
      );

      expect(shortageAmount(ar, shortage, 1), 'قطعة واحدة');
      expect(shortageAmount(ar, shortage, -1), 'سالب قطعة واحدة');
      expect(shortageAmount(en, shortage, 2), '2 pieces');
    });

    test('6 L of Castrol against 4 L loose reads as frame 03 draws it', () {
      final castrol = sampleProduct(
        id: 2,
        brand: 'Castrol',
        grade: '20W-50',
        sealedQty: 0,
        looseMl: 4000,
      );
      final shortage = shortageFor(
        sampleLine(
          product: castrol,
          unit: LineUnit.liter,
          qty: 6000,
          listPrice: const Money.pounds(215),
        ),
        const [],
      )!;

      expect(
        shortageNote(ar, shortage),
        'المتاح 4 لتر بس · بعد البيع هيبقى سالب 2 لتر',
      );
      expect(
        shortageNote(en, shortage),
        'Only 4 L available · minus 2 L after the sale',
      );
      expect(shortageAmount(ar, shortage, shortage.requested), '6 لتر');
    });

    test('a container line counts containers', () {
      final shortage = shortageFor(
        sampleLine(product: sampleProduct(sealedQty: 1), qty: 3),
        const [],
      )!;

      expect(
        shortageNote(ar, shortage),
        'المتاح جركن واحد بس · بعد البيع هيبقى سالب جركنين',
      );
      expect(shortageAmount(ar, shortage, shortage.requested), '3 جراكن');
    });

    test('half litres keep their fraction', () {
      final shortage = shortageFor(
        sampleLine(
          product: sampleProduct(sealedQty: 0),
          unit: LineUnit.liter,
          qty: 4000,
        ),
        const [],
      )!;

      expect(
        shortageNote(ar, shortage),
        'المتاح 2.5 لتر بس · بعد البيع هيبقى سالب 1.5 لتر',
      );
    });

    test('a stock already below zero reads as a negative available', () {
      final shortage = shortageFor(
        sampleLine(
          product: sampleProduct(sealedQty: 0, looseMl: -2000),
          unit: LineUnit.liter,
          qty: 1000,
        ),
        const [],
      )!;

      expect(
        shortageNote(ar, shortage),
        'المتاح سالب 2 لتر بس · بعد البيع هيبقى سالب 3 لتر',
      );
    });
  });

  group('InvoiceText', () {
    const name = '\u2068أحمد سعيد\u2069';
    const shop = '\u2068زيوت التحرير\u2069';
    const head =
        'أهلًا يا $name، دي فاتورتك رقم 1065 من $shop. الإجمالي 3,090 ج.م';

    test(
      'a cash invoice greets the customer with the number, shop and total',
      () {
        expect(
          sampleInvoice(
            customerName: 'أحمد سعيد',
            isDebt: false,
            plate: null,
            paid: Money.zero,
          ).whatsappMessage(ar, 'زيوت التحرير', today: _today),
          head,
        );
      },
    );

    test('a part-paid آجل invoice adds what remains', () {
      expect(
        sampleInvoice(
          customerName: 'أحمد سعيد',
        ).whatsappMessage(ar, 'زيوت التحرير', today: _today),
        '$head، والباقي 2,090 ج.م',
      );
    });

    test(
      'a fully paid آجل invoice still shows what remains and never «المدفوع»',
      () {
        final message = sampleInvoice(
          customerName: 'أحمد سعيد',
          paid: const Money.pounds(3090),
        ).whatsappMessage(ar, 'زيوت التحرير', today: _today);

        expect(message, '$head، والباقي 0 ج.م');
        expect(message.contains('المدفوع'), isFalse);
      },
    );

    test('a customer whose one debt is this invoice gets no balance line', () {
      final message = sampleInvoice(
        customerName: 'أحمد سعيد',
        owed: const Money.pounds(2090),
      ).whatsappMessage(ar, 'زيوت التحرير', today: _today);

      expect(message, '$head، والباقي 2,090 ج.م');
    });

    group('the balance line', () {
      final cash = sampleInvoice(
        customerName: 'أحمد سعيد',
        isDebt: false,
        plate: null,
        paid: Money.zero,
        owed: const Money.pounds(1250),
      );
      final debt = sampleInvoice(
        customerName: 'أحمد سعيد',
        owed: const Money.pounds(3340),
      );

      test('a cash invoice of a customer who owes ends with it, in bold', () {
        expect(
          cash.whatsappMessage(ar, 'زيوت التحرير', today: _today),
          '$head\n*إجمالي حسابك لحد النهارده: 1,250 ج.م*',
        );
      });

      test('a آجل invoice ends with it when others are open', () {
        expect(
          debt.whatsappMessage(ar, 'زيوت التحرير', today: _today),
          '$head، والباقي 2,090 ج.م\n*إجمالي حسابك لحد النهارده: 3,340 ج.م*',
        );
      });

      test('a paid-off آجل invoice still names what is owed elsewhere', () {
        expect(
          sampleInvoice(
            customerName: 'أحمد سعيد',
            paid: const Money.pounds(3090),
            owed: const Money.pounds(500),
          ).whatsappMessage(ar, 'زيوت التحرير', today: _today),
          '$head، والباقي 0 ج.م\n*إجمالي حسابك لحد النهارده: 500 ج.م*',
        );
      });
    });

    group('the next oil change line', () {
      const line =
          'معاد تغيير الزيت الجاي يوم 11 أكتوبر تقريبًا، نشوفك بالسلامة';

      Invoice oil({DateTime? remindOn, Money? owed}) => sampleInvoice(
        customerName: 'أحمد سعيد',
        isDebt: owed != null,
        plate: owed == null ? null : 'ن ص ق 7310',
        paid: owed == null ? Money.zero : const Money.pounds(1000),
        owed: owed ?? Money.zero,
        lines: [
          sampleInvoiceLine(
            name: 'Castrol Magnatec 10W-40',
            brand: 'Castrol',
            grade: '10W-40',
          ),
        ],
        remindOn: remindOn,
      );

      final cash = oil(remindOn: DateTime(2026, 10, 11));

      String message(Invoice invoice, {DateTime? today}) =>
          invoice.whatsappMessage(ar, 'زيوت التحرير', today: today ?? _today);

      test('a reminder ahead ends the caption with its day', () {
        expect(message(cash), '$head\n$line');
      });

      test('a reminder due today is still said, whatever the hour', () {
        expect(
          message(
            oil(remindOn: DateTime(2026, 9, 25)),
          ).endsWith('يوم 25 سبتمبر تقريبًا، نشوفك بالسلامة'),
          isTrue,
        );
      });

      test('a day already past adds nothing', () {
        expect(message(cash, today: DateTime(2026, 10, 12, 8)), head);
      });

      test('an invoice with no reminder adds nothing', () {
        expect(message(oil()), head);
      });

      test('it follows the balance line and the آجل remainder', () {
        final owing = oil(
          remindOn: DateTime(2026, 10, 11),
          owed: const Money.pounds(3340),
        );

        expect(
          message(owing),
          '$head، والباقي 2,090 ج.م\n*إجمالي حسابك لحد النهارده: 3,340 ج.م*\n$line',
        );
      });
    });

    group('the next gearbox oil change line', () {
      const engineLine =
          'معاد تغيير الزيت الجاي يوم 11 أكتوبر تقريبًا، نشوفك بالسلامة';

      Invoice both(Map<OilKind, DateTime> days) => sampleInvoice(
        customerName: 'أحمد سعيد',
        isDebt: false,
        plate: null,
        paid: Money.zero,
        lines: [
          sampleInvoiceLine(
            name: 'Castrol Magnatec 10W-40',
            brand: 'Castrol',
            grade: '10W-40',
          ),
          sampleInvoiceLine(
            productId: 2,
            name: 'Mobil Gear 80W-90',
            brand: 'Mobil',
            grade: '80W-90',
            sizeMl: 1000,
            qty: 2,
          ),
        ],
        reminders: {
          for (final MapEntry(:key, :value) in days.entries)
            key: (remindOn: value, sentAt: null),
        },
      );

      String message(Invoice invoice) =>
          invoice.whatsappMessage(ar, 'زيوت التحرير', today: _today);

      test(
        'the caption adds «معاد تغيير زيت الفتيس الجاي يوم 10 مارس 2027 تقريبًا» after the engine line',
        () {
          final text = message(
            both({
              OilKind.engine: DateTime(2026, 10, 11),
              OilKind.gearbox: DateTime(2027, 3, 10),
            }),
          );

          expect(text.split('\n').skip(1), [
            engineLine,
            'معاد تغيير زيت الفتيس الجاي يوم 10 مارس 2027 تقريبًا',
          ]);
        },
      );

      test('a gearbox reminder alone adds only its own line', () {
        final text = message(both({OilKind.gearbox: DateTime(2027, 3, 10)}));

        expect(text.split('\n').skip(1), [
          'معاد تغيير زيت الفتيس الجاي يوم 10 مارس 2027 تقريبًا',
        ]);
      });

      test('a past gearbox day adds no line', () {
        final text = message(
          both({
            OilKind.engine: DateTime(2026, 10, 11),
            OilKind.gearbox: DateTime(2026, 9, 24),
          }),
        );

        expect(text.split('\n').skip(1), [engineLine]);
      });

      test('a gearbox day today is still said', () {
        final text = message(both({OilKind.gearbox: DateTime(2026, 9, 25)}));

        expect(
          text.endsWith('معاد تغيير زيت الفتيس الجاي يوم 25 سبتمبر تقريبًا'),
          isTrue,
        );
      });
    });
  });
}
