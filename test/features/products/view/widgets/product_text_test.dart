import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/view/widgets/product_text.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/products.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('a size of 0 is a piece, 1 L or less a bottle, more a jerrycan', () {
    expect(unitNoun(0), UnitNoun.piece);
    expect(unitNoun(1000), UnitNoun.bottle);
    expect(unitNoun(4000), UnitNoun.jerrycan);
    expect(samplePiece().noun, UnitNoun.piece);
  });

  test('a piece reads by its name and by the piece, never by a size', () {
    final piece = samplePiece();

    expect(piece.title(ar), 'فلتر زيت');
    expect(piece.sizedTitle(ar), 'فلتر زيت');
    expect(piece.identity(ar), 'سعر وتكلفة متوسطين');
    expect(piece.identity(en), 'Average price and cost');
    expect(piece.saleModeBadge(ar), 'بالقطعة');
    expect(piece.stockLine(ar), '12 قطعة');
    expect(piece.stockLine(en), '12 pieces');
    expect(piece.priceLine(ar), 'القطعة 150');
    expect(
      samplePiece(sealedQty: -2).stockLine(ar),
      'سالب قطعتين · راجع العدّ',
    );
  });

  test('a product sold both ways shows sealed and loose stock', () {
    expect(sampleProduct().stockLine(ar), '12 جركن · 2.5 لتر سايب');
    expect(sampleProduct().stockLine(en), '12 jerrycans · 2.5 L loose');
  });

  test('a 1 L product counts bottles, and sealed-only hides loose stock', () {
    final total = sampleProduct(
      sizeMl: 1000,
      saleMode: SaleMode.whole,
      sealedQty: 18,
      looseMl: 0,
    );

    expect(total.stockLine(ar), '18 عبوة');
    expect(total.priceLine(ar), 'عبوة 950');
  });

  test('counts take the Arabic plural forms', () {
    String sealed(int count) => sampleProduct(
      saleMode: SaleMode.whole,
      sealedQty: count,
      looseMl: 0,
    ).stockLine(ar);

    expect(sealed(1), 'جركن واحد');
    expect(sealed(2), 'جركنين');
    expect(sealed(6), '6 جراكن');
    expect(sealed(12), '12 جركن');
  });

  test('negative stock says so and asks for a recount', () {
    final castrol = sampleProduct(sealedQty: 0, looseMl: -2000);

    expect(castrol.stockLine(ar), '0 جركن · سالب 2 لتر · راجع العدّ');
  });

  test('prices follow the sale mode', () {
    expect(sampleProduct().priceLine(ar), 'جركن 950 · لتر 260');
    expect(sampleProduct(saleMode: SaleMode.liter).priceLine(ar), 'لتر 260');
  });

  test('an unnamed product gets a name from brand, grade and size', () {
    expect(sampleProduct().title(ar), '\u2068Mobil 5W-30\u2069 — 4 لتر');
    expect(
      sampleProduct(name: 'Mobil Super 5W-30').title(ar),
      'Mobil Super 5W-30',
    );
    expect(
      sampleProduct().identity(en),
      '\u2068Mobil\u2069 · \u20685W-30\u2069 · 4 L',
    );
  });

  test('a sized title always ends with the size', () {
    final named = sampleProduct(name: 'Mobil Super 5W-30');

    expect(named.sizedTitle(ar), '\u2068Mobil Super 5W-30\u2069 — 4 لتر');
    expect(named.sizedTitle(en), '\u2068Mobil Super 5W-30\u2069 — 4 L');
    expect(sampleProduct().sizedTitle(ar), sampleProduct().title(ar));
  });

  test('a product of 1 L or less counts bottles', () {
    expect(sampleProduct(sizeMl: 1000).noun, UnitNoun.bottle);
    expect(sampleProduct(sizeMl: 4000).noun, UnitNoun.jerrycan);
  });

  test('the stock line can show a given stock', () {
    final mobil = sampleProduct();
    final bottles = sampleProduct(
      sizeMl: 1000,
      saleMode: SaleMode.whole,
      sealedQty: 18,
      looseMl: 0,
    );

    expect(
      mobil.stockLine(ar, (sealedQty: 11, looseMl: 3500)),
      '11 جركن · 3.5 لتر سايب',
    );
    expect(
      mobil.stockLine(en, (sealedQty: 11, looseMl: 3500)),
      '11 jerrycans · 3.5 L loose',
    );
    expect(bottles.stockLine(ar, (sealedQty: 16, looseMl: 0)), '16 عبوة');
  });

  test('a given stock decides the recount, not the product', () {
    expect(
      sampleProduct().stockLine(ar, (sealedQty: 0, looseMl: -2000)),
      '0 جركن · سالب 2 لتر · راجع العدّ',
    );
    expect(
      sampleProduct(sealedQty: -1).stockLine(ar, (sealedQty: 2, looseMl: 0)),
      'جركنين · 0 لتر سايب',
    );
  });

  test(
    'used oil is named by its name, and its identity says it has no stock',
    () {
      final usedOil = sampleUsedOil();

      expect(usedOil.title(ar), 'زيت مستعمل');
      expect(usedOil.sizedTitle(ar), '\u2068زيت مستعمل\u2069 — 20 لتر');
      expect(usedOil.identity(ar), '20 لتر · من غير مخزون');
      expect(usedOil.identity(en), '20 L · no stock');
    },
  );

  test('a used piece is named alone, sold by the piece, with no stock', () {
    final usedPiece = sampleUsedOil(name: 'فلاتر مستعملة', sizeMl: pieceSizeMl);

    expect(usedPiece.sizedTitle(ar), 'فلاتر مستعملة');
    expect(usedPiece.identity(ar), 'بالقطعة · من غير مخزون');
    expect(usedPiece.saleModeBadge(ar), 'بالقطعة');
    expect(usedPiece.noun, UnitNoun.piece);
  });
}
