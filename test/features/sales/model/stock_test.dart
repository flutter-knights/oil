import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/stock.dart';

import '../../../support/products.dart';
import '../../../support/sales.dart';

StockLevel _after(
  StockLevel stock,
  LineUnit unit,
  int qty, {
  int sizeMl = 4000,
}) => stockAfter(stock, sizeMl: sizeMl, unit: unit, qty: qty);

final _castrol = sampleProduct(
  id: 2,
  brand: 'Castrol',
  grade: 'GTX 20W-50',
  sealedQty: 0,
  looseMl: 4000,
);

void main() {
  group('stockAfter', () {
    test('a container line takes sealed containers only', () {
      expect(_after((sealedQty: 12, looseMl: 2500), LineUnit.whole, 2), (
        sealedQty: 10,
        looseMl: 2500,
      ));
    });

    test('a litre line the loose oil covers opens nothing', () {
      expect(_after((sealedQty: 12, looseMl: 2500), LineUnit.liter, 2000), (
        sealedQty: 12,
        looseMl: 500,
      ));
      expect(_after((sealedQty: 12, looseMl: 2500), LineUnit.liter, 2500), (
        sealedQty: 12,
        looseMl: 0,
      ));
    });

    test('3 L from 12 jerrycans and 2.5 L loose opens one container', () {
      expect(_after((sealedQty: 12, looseMl: 2500), LineUnit.liter, 3000), (
        sealedQty: 11,
        looseMl: 3500,
      ));
    });

    test('a litre line opens as many containers as it needs', () {
      expect(_after((sealedQty: 5, looseMl: 1000), LineUnit.liter, 10000), (
        sealedQty: 2,
        looseMl: 3000,
      ));
      expect(
        _after((sealedQty: 18, looseMl: 0), LineUnit.liter, 2000, sizeMl: 1000),
        (sealedQty: 16, looseMl: 0),
      );
    });

    test('once every container is open, loose oil goes negative', () {
      expect(_after((sealedQty: 1, looseMl: 500), LineUnit.liter, 6000), (
        sealedQty: 0,
        looseMl: -1500,
      ));
    });

    test('with nothing sealed, loose oil goes negative', () {
      expect(_after((sealedQty: 0, looseMl: 4000), LineUnit.liter, 6000), (
        sealedQty: 0,
        looseMl: -2000,
      ));
      expect(_after((sealedQty: -2, looseMl: 0), LineUnit.liter, 1000), (
        sealedQty: -2,
        looseMl: -1000,
      ));
    });

    test('a container line can take sealed stock below zero', () {
      expect(_after((sealedQty: 1, looseMl: 0), LineUnit.whole, 3), (
        sealedQty: -2,
        looseMl: 0,
      ));
    });
  });

  group('stockRestored', () {
    test('a container line returns sealed containers', () {
      expect(
        stockRestored(
          (sealedQty: 10, looseMl: 2500),
          unit: LineUnit.whole,
          qty: 2,
        ),
        (sealedQty: 12, looseMl: 2500),
      );
    });

    test('a litre line returns loose oil, never re-sealing a container', () {
      expect(
        stockRestored(
          (sealedQty: 11, looseMl: 3500),
          unit: LineUnit.liter,
          qty: 3000,
        ),
        (sealedQty: 11, looseMl: 6500),
      );
    });

    test('restoring the amount a sale took conserves the total volume', () {
      const start = (sealedQty: 6, looseMl: 1000);
      final sold = stockAfter(
        start,
        sizeMl: 20000,
        unit: LineUnit.liter,
        qty: 3000,
      );
      final back = stockRestored(sold, unit: LineUnit.liter, qty: 3000);
      final startTotal = start.sealedQty * 20000 + start.looseMl;
      final backTotal = back.sealedQty * 20000 + back.looseMl;

      expect(backTotal, startTotal);
    });
  });

  group('shortageFor', () {
    test('a line the stock covers has none', () {
      expect(shortageFor(sampleLine(qty: 12), []), isNull);
      expect(
        shortageFor(sampleLine(unit: LineUnit.liter, qty: 3000), []),
        isNull,
      );
    });

    test('6 L of Castrol from 4 L loose is 2 L short', () {
      final line = sampleLine(
        product: _castrol,
        unit: LineUnit.liter,
        qty: 6000,
      );

      expect(
        shortageFor(line, []),
        Shortage(line: line, requested: 6000, available: 4000, after: -2000),
      );
    });

    test('a container line is short in containers', () {
      final line = sampleLine(product: sampleProduct(sealedQty: 1), qty: 3);

      expect(
        shortageFor(line, []),
        Shortage(line: line, requested: 3, available: 1, after: -2),
      );
    });

    test('earlier lines of the same product are taken first', () {
      final line = sampleLine(qty: 3);

      expect(
        shortageFor(line, [sampleLine(qty: 10)]),
        Shortage(line: line, requested: 3, available: 2, after: -1),
      );
    });

    test('an earlier litre line opens containers a later line wanted', () {
      final mobil = sampleProduct(sealedQty: 2, looseMl: 0);
      final line = sampleLine(product: mobil, qty: 2);

      expect(
        shortageFor(line, [
          sampleLine(product: mobil, unit: LineUnit.liter, qty: 1000),
        ]),
        Shortage(line: line, requested: 2, available: 1, after: -1),
      );
    });

    test('earlier lines apply in their order', () {
      final mobil = sampleProduct(sealedQty: 1, looseMl: 0);
      final litre = sampleLine(product: mobil, unit: LineUnit.liter, qty: 1000);
      final container = sampleLine(product: mobil, qty: 1);
      final line = sampleLine(product: mobil, unit: LineUnit.liter, qty: 3000);

      expect(shortageFor(line, [litre, container]), isNull);
      expect(
        shortageFor(line, [container, litre]),
        Shortage(line: line, requested: 3000, available: -1000, after: -4000),
      );
    });

    test('lines of other products are ignored', () {
      expect(
        shortageFor(sampleLine(qty: 12), [
          sampleLine(product: _castrol, qty: 12),
        ]),
        isNull,
      );
    });

    test('a stock already negative reads as a negative available', () {
      final line = sampleLine(
        product: sampleProduct(sealedQty: 0, looseMl: -2000),
        unit: LineUnit.liter,
        qty: 1000,
      );

      expect(
        shortageFor(line, []),
        Shortage(line: line, requested: 1000, available: -2000, after: -3000),
      );
    });

    test('used oil is never short, alone or after earlier used-oil lines', () {
      final usedOil = sampleUsedOil();

      expect(shortageFor(sampleLine(product: usedOil, qty: 3), []), isNull);
      expect(
        shortageFor(sampleLine(product: usedOil), [
          sampleLine(product: usedOil, qty: 5),
        ]),
        isNull,
      );
    });
  });
}
