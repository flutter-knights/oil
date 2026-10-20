import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';

import '../../../support/sales.dart';

void main() {
  test('only a debt sale has something remaining', () {
    final partial = sampleSummary(
      isDebt: true,
      plate: 'ن ص ق 7310',
      paid: const Money.pounds(1000),
    );

    expect(partial.remaining, const Money.pounds(2090));
    expect(sampleSummary().remaining, Money.zero);
  });

  test('a voided debt sale owes nothing', () {
    final voided = sampleSummary(
      isDebt: true,
      plate: 'ن ص ق 7310',
      paid: const Money.pounds(1000),
      isVoided: true,
    );

    expect(voided.remaining, Money.zero);
  });
}
