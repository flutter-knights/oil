import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('used oil reads as 05 and 04 say it', () {
    expect(ar.usedOil, 'زيت مستعمل');
    expect(ar.usedOilHint, 'من غير مخزون ولا تكلفة، وسعره كله ربح');
    expect(ar.usedOilIdentity('20'), '20 لتر · من غير مخزون');
  });

  test('every used-oil string has English', () {
    expect(en.usedOil, 'Used oil');
    expect(en.usedOilHint, 'No stock, no cost: its whole price is profit');
    expect(en.usedOilIdentity('20'), '20 L · no stock');
  });
}
