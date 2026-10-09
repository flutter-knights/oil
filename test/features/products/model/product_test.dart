import 'package:flutter_test/flutter_test.dart';

import '../../../support/products.dart';

void main() {
  group('isRunningLow', () {
    test('a negative product is low, sealed or loose, at any threshold', () {
      expect(sampleProduct(sealedQty: -2, looseMl: 0).isRunningLow, isTrue);
      expect(sampleProduct(sealedQty: 0, looseMl: -2000).isRunningLow, isTrue);
      expect(sampleProduct(sealedQty: 5, looseMl: -500).isRunningLow, isTrue);
    });

    test('a product at or below its threshold is low', () {
      expect(sampleProduct(sealedQty: 3, looseMl: 0).isRunningLow, isTrue);
      expect(sampleProduct(sealedQty: 2, looseMl: 1500).isRunningLow, isTrue);
      expect(
        sampleProduct(sealedQty: 2, looseMl: 0, minSealed: 5).isRunningLow,
        isTrue,
      );
    });

    test('a product above its threshold is not, however little is loose', () {
      expect(sampleProduct(sealedQty: 4, looseMl: 0).isRunningLow, isFalse);
      expect(sampleProduct(sealedQty: 6, minSealed: 5).isRunningLow, isFalse);
      expect(sampleProduct().isRunningLow, isFalse);
    });

    test('a threshold of 0 warns only once the product is negative', () {
      expect(
        sampleProduct(sealedQty: 0, looseMl: 0, minSealed: 0).isRunningLow,
        isFalse,
      );
      expect(
        sampleProduct(sealedQty: -1, looseMl: 0, minSealed: 0).isRunningLow,
        isTrue,
      );
      expect(
        sampleProduct(sealedQty: 0, looseMl: -1000, minSealed: 0).isRunningLow,
        isTrue,
      );
    });

    test('a stopped product never is, at its threshold or negative', () {
      final stoppedAt = DateTime(2026, 9, 20);

      expect(
        sampleProduct(
          sealedQty: 3,
          looseMl: 0,
          stoppedAt: stoppedAt,
        ).isRunningLow,
        isFalse,
      );
      expect(
        sampleProduct(
          sealedQty: 0,
          looseMl: -2000,
          stoppedAt: stoppedAt,
        ).isRunningLow,
        isFalse,
      );
    });
  });
}
