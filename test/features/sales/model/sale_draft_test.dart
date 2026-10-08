import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/line_unit.dart';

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
}
