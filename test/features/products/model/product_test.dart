import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/product.dart';

import '../../../support/products.dart';

void main() {
  group('byPiece', () {
    test('only a product with no size is sold by the piece', () {
      expect(samplePiece().byPiece, isTrue);
      expect(sampleProduct().byPiece, isFalse);
      expect(sampleUsedOil().byPiece, isFalse);
    });

    test('a piece at its threshold is running low', () {
      expect(samplePiece(sealedQty: 3).isRunningLow, isTrue);
      expect(samplePiece(sealedQty: 4).isRunningLow, isFalse);
    });
  });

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

    test('used oil never is, at a threshold or negative', () {
      final low = sampleProduct(sealedQty: 3, looseMl: 0);

      expect(sampleUsedOil(minSealed: 3).isRunningLow, isFalse);
      expect(sampleUsedOil(sealedQty: -1, minSealed: 3).isRunningLow, isFalse);
      expect(runningLow([sampleUsedOil(minSealed: 3), low]), [low]);
    });
  });

  test(
    'runningLow puts the negative first, then the rest, each in input order',
    () {
      final low = sampleProduct(id: 1, sealedQty: 2, looseMl: 0);
      final healthy = sampleProduct(id: 2);
      final negative = sampleProduct(id: 3, sealedQty: 0, looseMl: -1000);
      final atThreshold = sampleProduct(id: 4, sealedQty: 3, looseMl: 0);
      final stopped = sampleProduct(
        id: 5,
        sealedQty: -1,
        stoppedAt: DateTime(2026, 9, 20),
      );
      final belowZero = sampleProduct(id: 6, sealedQty: -2, looseMl: 0);

      expect(
        runningLow([low, healthy, negative, atThreshold, stopped, belowZero]),
        [negative, belowZero, low, atThreshold],
      );
      expect(runningLow([healthy, stopped]), isEmpty);
    },
  );

  group('costAbove', () {
    for (final (why, cost, sizeMl, wholePrice, literPrice, expected) in [
      (
        'a 4 L container at 100 a litre covers 400',
        const Money.pounds(400),
        4000,
        null,
        const Money.pounds(100),
        (whole: false, liter: false),
      ),
      (
        'but not 401',
        const Money.pounds(401),
        4000,
        null,
        const Money.pounds(100),
        (whole: false, liter: true),
      ),
      (
        'a whole price equal to the cost is allowed',
        const Money.pounds(950),
        4000,
        const Money.pounds(950),
        null,
        (whole: false, liter: false),
      ),
      (
        'a piaster less is not',
        const Money.pounds(950),
        4000,
        const Money(94999),
        null,
        (whole: true, liter: false),
      ),
      (
        'the whole price is checked on its own',
        const Money.pounds(1000),
        4000,
        const Money.pounds(950),
        const Money.pounds(260),
        (whole: true, liter: false),
      ),
      (
        'the litre price is checked on its own',
        const Money.pounds(1000),
        4000,
        const Money.pounds(1100),
        const Money.pounds(240),
        (whole: false, liter: true),
      ),
      (
        'a part-litre container counts piasters',
        const Money(5050),
        500,
        null,
        const Money(10100),
        (whole: false, liter: false),
      ),
      (
        'a piaster over fails',
        const Money(5051),
        500,
        null,
        const Money(10100),
        (whole: false, liter: true),
      ),
      (
        'a piece has only a whole price',
        const Money.pounds(151),
        null,
        const Money.pounds(150),
        null,
        (whole: true, liter: false),
      ),
      (
        'no size skips the litre price',
        const Money.pounds(9999),
        null,
        const Money.pounds(10000),
        const Money.pounds(1),
        (whole: false, liter: false),
      ),
      (
        'no price never fails',
        const Money.pounds(9999),
        4000,
        null,
        null,
        (whole: false, liter: false),
      ),
      (
        'a nine-digit litre price over 100,000 L never wraps below the cost',
        const Money.pounds(1),
        100000000,
        null,
        const Money.pounds(999999999),
        (whole: false, liter: false),
      ),
    ]) {
      test(why, () {
        expect(
          costAbove(
            cost,
            sizeMl: sizeMl,
            wholePrice: wholePrice,
            literPrice: literPrice,
          ),
          expected,
        );
      });
    }
  });

  group('costAboveWith', () {
    final above = sampleProduct(
      wholePrice: const Money.pounds(800),
      literPrice: const Money.pounds(200),
    );

    test('nothing changed is never checked, even a cost already above', () {
      expect(above.costAboveWith(), (whole: false, liter: false));
      expect(
        above.costAboveWith(
          cost: const Money.pounds(820),
          wholePrice: const Money.pounds(800),
          literPrice: const Money.pounds(200),
        ),
        (whole: false, liter: false),
      );
    });

    test('a new cost is checked against both stored prices', () {
      expect(sampleProduct().costAboveWith(cost: const Money.pounds(951)), (
        whole: true,
        liter: false,
      ));
      expect(sampleProduct().costAboveWith(cost: const Money.pounds(1041)), (
        whole: true,
        liter: true,
      ));
    });

    test('a changed price is checked against the stored cost, alone', () {
      expect(
        above.costAboveWith(
          wholePrice: const Money.pounds(810),
          literPrice: const Money.pounds(200),
        ),
        (whole: true, liter: false),
      );
      expect(above.costAboveWith(literPrice: const Money.pounds(210)), (
        whole: false,
        liter: false,
      ));
    });
  });
}
