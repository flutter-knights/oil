import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/sale_line.dart';

import '../../../support/products.dart';
import '../../../support/sales.dart';

void main() {
  test('a draft totals its lines', () {
    final draft = sampleSaleDraft(
      lines: [
        sampleLine(qty: 2, unitPrice: const Money.pounds(900)),
        sampleLine(
          unit: LineUnit.liter,
          qty: 6000,
          listPrice: const Money.pounds(215),
        ),
      ],
    );

    expect(draft.total, const Money.pounds(3090));
    expect(sampleSaleDraft(lines: []).total, Money.zero);
  });

  test('visits names the kinds the lines make', () {
    final engine = sampleLine();
    final gear = sampleLine(
      product: sampleProduct(id: 2, grade: '80W-90', sizeMl: 1000),
      qty: 3,
    );

    expect(sampleSaleDraft(lines: [engine]).visits.keys, [OilKind.engine]);
    expect(sampleSaleDraft(lines: [gear]).visits.keys, [OilKind.gearbox]);
    expect(sampleSaleDraft(lines: [gear, engine]).visits.keys, [
      OilKind.engine,
      OilKind.gearbox,
    ]);
    final topUp = sampleLine(product: sampleProduct(sizeMl: 1000), qty: 1);
    expect(sampleSaleDraft(lines: [topUp]).visits, isEmpty);
  });

  test('an older used product with a gear word makes no visit', () {
    final used = sampleLine(
      product: sampleUsedOil(name: 'زيت فتيس مستعمل'),
      qty: 1,
    );

    expect(used.oilLine.usedOil, isTrue);
    expect(sampleSaleDraft(lines: [used]).visits, isEmpty);
  });
}
