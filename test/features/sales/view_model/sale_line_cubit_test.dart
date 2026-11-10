import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/view_model/sale_line_cubit.dart';
import 'package:oil/features/sales/view_model/sale_line_state.dart';

import '../../../support/products.dart';
import '../../../support/sales.dart';

void main() {
  final mobil = sampleProduct(
    name: 'Mobil Super 5W-30',
    barcode: '6221234567890',
  );
  final castrol = sampleProduct(
    id: 2,
    name: 'Castrol GTX 20W-50',
    brand: 'Castrol',
    grade: '20W-50',
    saleMode: SaleMode.liter,
    sealedQty: 0,
    looseMl: 4000,
  );
  final products = [mobil, castrol];
  late SaleLineCubit cubit;

  setUp(() {
    cubit = SaleLineCubit()..start(products: products, earlierLines: const []);
  });

  tearDown(() => cubit.close());

  test('a new line starts with no item, a count of one and no price', () {
    expect(cubit.state, SaleLineState(products: products));
    expect(cubit.state.units, isEmpty);
    expect(cubit.state.available, isNull);
    expect(cubit.state.line, isNull);
  });

  test('picking an item takes the first unit it sells at its list price', () {
    cubit.productSelected(mobil);

    expect(cubit.state.units, [LineUnit.whole, LineUnit.liter]);
    expect((cubit.state.unit, cubit.state.price), (LineUnit.whole, '950'));
    expect(cubit.state.line, sampleLine(product: mobil, qty: 1));

    cubit.productSelected(castrol);

    expect(cubit.state.units, [LineUnit.liter]);
    expect((cubit.state.unit, cubit.state.price), (LineUnit.liter, '260'));
  });

  test('a piece sells only whole, at its average cost', () {
    final piece = samplePiece();
    cubit.productSelected(piece);

    expect(cubit.state.units, [LineUnit.whole]);
    expect((cubit.state.unit, cubit.state.price), (LineUnit.whole, '150'));
    expect(cubit.state.line?.unitCost, const Money.pounds(100));
  });

  test('a lower price is a discount on each unit', () {
    cubit
      ..productSelected(mobil)
      ..qtyChanged(2)
      ..priceChanged('900');

    final line = cubit.state.line!;
    expect(
      line,
      sampleLine(product: mobil, unitPrice: const Money.pounds(900)),
    );
    expect(
      (line.discount, line.total, line.listTotal),
      (
        const Money.pounds(50),
        const Money.pounds(1800),
        const Money.pounds(1900),
      ),
    );
  });

  test('resetting the price puts the list price back', () {
    cubit
      ..productSelected(mobil)
      ..priceChanged('900')
      ..resetPrice();

    expect(cubit.state.price, '950');
  });

  test('changing the unit keeps the count and resets the price', () {
    cubit
      ..productSelected(mobil)
      ..qtyChanged(3)
      ..priceChanged('900')
      ..unitChanged(LineUnit.liter);

    expect((cubit.state.count, cubit.state.price), (3, '260'));
    expect(
      cubit.state.line,
      sampleLine(product: mobil, unit: LineUnit.liter, qty: 3000),
    );
  });

  test('the stock offered leaves out the earlier lines of the same item', () {
    cubit
      ..start(
        products: products,
        earlierLines: [
          sampleLine(product: mobil),
          sampleLine(product: mobil, unit: LineUnit.liter, qty: 3000),
          sampleLine(product: castrol, unit: LineUnit.liter, qty: 1000),
        ],
      )
      ..productSelected(mobil);

    expect(cubit.state.available, (sealedQty: 9, looseMl: 3500));

    cubit.productSelected(castrol);

    expect(cubit.state.available, (sealedQty: 0, looseMl: 3000));
  });

  test('an empty submit asks for the item and the price', () {
    cubit.submit();

    expect(cubit.state.errors, {
      SaleLineField.product: FieldError.required,
      SaleLineField.price: FieldError.required,
    });
    expect(cubit.state.result, isNull);
  });

  test('a price must be a whole number above zero', () {
    cubit
      ..productSelected(mobil)
      ..priceChanged('0')
      ..submit();

    expect(cubit.state.errors, {SaleLineField.price: FieldError.invalidNumber});

    cubit
      ..priceChanged('9.5')
      ..submit();

    expect(cubit.state.errors, {SaleLineField.price: FieldError.invalidNumber});
    expect(cubit.state.result, isNull);
  });

  test('a price below the cost is refused, and the cost itself is not', () {
    cubit
      ..productSelected(mobil)
      ..priceChanged('819')
      ..submit();

    expect(cubit.state.errors, {
      SaleLineField.price: FieldError.priceBelowCost,
    });
    expect(cubit.state.result, isNull);

    cubit
      ..priceChanged('820')
      ..submit();

    expect(cubit.state.errors, isEmpty);
    expect(cubit.state.result, isNotNull);
  });

  test('a litre is held to the cost of a litre', () {
    cubit
      ..productSelected(mobil)
      ..unitChanged(LineUnit.liter)
      ..priceChanged('204')
      ..submit();

    expect(cubit.state.errors, {
      SaleLineField.price: FieldError.priceBelowCost,
    });

    cubit
      ..priceChanged('205')
      ..submit();

    expect(cubit.state.errors, isEmpty);
  });

  test('a product already listed below its cost sells at its list price', () {
    final cheap = sampleProduct(wholePrice: const Money.pounds(800));
    cubit
      ..productSelected(cheap)
      ..submit();

    expect(cubit.state.errors, isEmpty);
    expect(cubit.state.result?.unitPrice, const Money.pounds(800));

    cubit
      ..priceChanged('799')
      ..submit();

    expect(cubit.state.errors, {
      SaleLineField.price: FieldError.priceBelowCost,
    });
  });

  test('a used-oil line has no cost to stay above', () {
    cubit
      ..productSelected(sampleUsedOil())
      ..priceChanged('1')
      ..submit();

    expect(cubit.state.errors, isEmpty);
  });

  test('typing a price clears its error, and picking an item clears both', () {
    cubit
      ..submit()
      ..priceChanged('900');

    expect(cubit.state.errors, {SaleLineField.product: FieldError.required});

    cubit.productSelected(mobil);

    expect(cubit.state.errors, isEmpty);
  });

  test('a valid submit hands back the line', () {
    cubit
      ..productSelected(mobil)
      ..qtyChanged(2)
      ..priceChanged('900')
      ..submit();

    expect(
      cubit.state.result,
      sampleLine(product: mobil, unitPrice: const Money.pounds(900)),
    );
    expect(cubit.state.errors, isEmpty);
  });

  test('a grouped price parses', () {
    cubit
      ..productSelected(mobil)
      ..priceChanged('1,000');

    expect(cubit.state.unitPrice, const Money.pounds(1000));
  });

  test('editing starts from the line, its litres as a count', () {
    final initial = sampleLine(
      product: castrol,
      unit: LineUnit.liter,
      qty: 6000,
      unitPrice: const Money.pounds(215),
    );

    cubit.start(products: products, earlierLines: const [], initial: initial);

    expect(
      (
        cubit.state.product,
        cubit.state.unit,
        cubit.state.count,
        cubit.state.price,
      ),
      (castrol, LineUnit.liter, 6, '215'),
    );
    expect(cubit.state.line, initial);
  });

  test('by the litre the count steps down from a litre to a quarter', () {
    cubit
      ..productSelected(castrol)
      ..qtyChanged(0);
    expect(cubit.state.line?.qty, 750);

    cubit.qtyChanged(-1);
    expect(cubit.state.line?.qty, 500);

    cubit.qtyChanged(-2);
    expect(cubit.state.line?.qty, 250);
    expect(cubit.state.line?.total, const Money.pounds(65));
  });

  test('a fraction of a litre sells at the litre price and takes stock', () {
    cubit
      ..productSelected(castrol)
      ..qtyChanged(-2)
      ..submit();

    expect(cubit.state.errors, isEmpty);
    expect(
      cubit.state.result,
      sampleLine(
        product: castrol,
        unit: LineUnit.liter,
        qty: 250,
        unitPrice: const Money.pounds(260),
      ),
    );
  });

  test('a saved quarter litre starts the sheet at a quarter', () {
    final initial = sampleLine(
      product: castrol,
      unit: LineUnit.liter,
      qty: 250,
    );

    cubit.start(products: products, earlierLines: const [], initial: initial);

    expect(cubit.state.count, -2);
    expect(cubit.state.line, initial);
  });

  test('leaving litres for containers raises a fraction to one container', () {
    cubit
      ..productSelected(mobil)
      ..unitChanged(LineUnit.liter)
      ..qtyChanged(-1)
      ..unitChanged(LineUnit.whole);

    expect(cubit.state.count, 1);

    cubit
      ..productSelected(castrol)
      ..qtyChanged(-2)
      ..productSelected(mobil);

    expect(cubit.state.count, 1);
  });

  test('clearing the item clears its price', () {
    cubit
      ..productSelected(mobil)
      ..productCleared();

    expect(
      (cubit.state.product, cubit.state.price, cubit.state.line),
      (null, '', null),
    );
  });

  test('an unchanged price emits nothing, so the field never echoes', () async {
    cubit.productSelected(mobil);
    final emitted = <SaleLineState>[];
    final subscription = cubit.stream.listen(emitted.add);

    cubit.priceChanged('950');
    await Future<void>.delayed(Duration.zero);

    expect(emitted, isEmpty);
    await subscription.cancel();
  });

  test('a scanned barcode picks its item at the first unit and list price', () {
    cubit.barcodeScanned('6221234567890');

    expect(cubit.state.product, mobil);
    expect((cubit.state.unit, cubit.state.price), (LineUnit.whole, '950'));
    expect(cubit.state.line, sampleLine(product: mobil, qty: 1));
  });

  test('a scan that finds the item clears its error', () {
    cubit
      ..submit()
      ..barcodeScanned('6221234567890');

    expect(cubit.state.errors.containsKey(SaleLineField.product), isFalse);
  });

  test('an unknown barcode says so and picks nothing, scan after scan', () {
    cubit.barcodeScanned('999');

    expect(cubit.state.product, isNull);
    expect(cubit.state.errors, {
      SaleLineField.product: FieldError.unknownBarcode,
    });

    cubit.barcodeScanned('999');

    expect(cubit.state.errors, {
      SaleLineField.product: FieldError.unknownBarcode,
    });
  });

  test('picking from the list after a miss clears the error', () {
    cubit
      ..barcodeScanned('999')
      ..productSelected(castrol);

    expect(cubit.state.product, castrol);
    expect(cubit.state.errors, isEmpty);
  });

  test('Enter on an exact barcode picks its item', () {
    cubit.searchSubmitted(' 6221234567890 ');

    expect(cubit.state.product, mobil);
  });

  test('Enter on a name or part of a barcode changes nothing', () {
    final before = cubit.state;

    cubit
      ..searchSubmitted('Mobil')
      ..searchSubmitted('622123')
      ..searchSubmitted('');

    expect(cubit.state, before);
  });
}
