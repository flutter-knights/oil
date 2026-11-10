import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('used products read as 05 and 04 say them', () {
    expect(ar.usedOil, 'مستعمل (هالك)');
    expect(
      ar.usedOilHint,
      'زيت أو فلاتر مستعملة: من غير مخزون ولا تكلفة، وسعره كله ربح',
    );
    expect(ar.usedOilIdentity('20'), '20 لتر · من غير مخزون');
    expect(ar.usedPieceIdentity, 'بالقطعة · من غير مخزون');
    expect(ar.saleModeContainer, 'بالجركن');
  });

  test('every used-product string has English', () {
    expect(en.usedOil, 'Used (scrap)');
    expect(
      en.usedOilHint,
      'Used oil or filters: no stock and no cost, so all of its price is profit',
    );
    expect(en.usedOilIdentity('20'), '20 L · no stock');
    expect(en.usedPieceIdentity, 'By the piece · no stock');
    expect(en.saleModeContainer, 'By the container');
  });
}
