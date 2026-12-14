import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_icons.dart';

const _codepoints = [
  (AppIcons.home, 0xe0f5),
  (AppIcons.sales, 0xe3d3),
  (AppIcons.products, 0xe129),
  (AppIcons.debts, 0xe204),
  (AppIcons.settings, 0xe29a),
  (AppIcons.customers, 0xe1a4),
  (AppIcons.backup, 0xe088),
  (AppIcons.spreadsheet, 0xe326),
  (AppIcons.warning, 0xe193),
  (AppIcons.restore, 0xe148),
  (AppIcons.share, 0xe156),
  (AppIcons.phone, 0xe133),
  (AppIcons.contact, 0xe09c),
  (AppIcons.back, 0xe06e),
  (AppIcons.forward, 0xe06f),
  (AppIcons.add, 0xe13d),
  (AppIcons.remove, 0xe11c),
  (AppIcons.close, 0xe1b2),
  (AppIcons.search, 0xe151),
  (AppIcons.success, 0xe226),
  (AppIcons.error, 0xe077),
  (AppIcons.empty, 0xe0f7),
  (AppIcons.edit, 0xe1f9),
  (AppIcons.menu, 0xe0b7),
  (AppIcons.collapse, 0xe070),
  (AppIcons.expand, 0xe06d),
  (AppIcons.scanBarcode, 0xe535),
  (AppIcons.torch, 0xe0d3),
  (AppIcons.torchOff, 0xe0d4),
  (AppIcons.cameraOff, 0xe065),
  (AppIcons.store, 0xe3e4),
];

Future<bool> _mirrors(
  WidgetTester tester,
  IconData icon,
  TextDirection direction,
) async {
  await tester.pumpWidget(
    Directionality(textDirection: direction, child: Icon(icon)),
  );
  return find
      .descendant(of: find.byType(Icon), matching: find.byType(Transform))
      .evaluate()
      .isNotEmpty;
}

void main() {
  test('every icon is a Lucide glyph from the app font', () {
    for (final (icon, codepoint) in _codepoints) {
      expect(icon.codePoint, codepoint);
      expect(icon.fontFamily, 'Lucide');
      expect(icon.fontPackage, isNull);
    }
  });

  test('the WhatsApp icon is Font Awesome’s brand glyph, not a Lucide one', () {
    expect(AppIcons.whatsapp.codePoint, 0xf232);
    expect(AppIcons.whatsapp.fontFamily, 'FontAwesomeBrands');
    expect(AppIcons.whatsapp.fontPackage, isNull);
    expect(AppIcons.whatsapp.matchTextDirection, isFalse);
  });

  for (final (name, icon) in [
    ('back', AppIcons.back),
    ('forward', AppIcons.forward),
  ]) {
    testWidgets('$name mirrors in Arabic and not in English', (tester) async {
      expect(await _mirrors(tester, icon, TextDirection.rtl), isTrue);
      expect(await _mirrors(tester, icon, TextDirection.ltr), isFalse);
    });
  }

  for (final (name, icon) in [
    ('restore', AppIcons.restore),
    ('collapse', AppIcons.collapse),
    ('expand', AppIcons.expand),
  ]) {
    testWidgets('$name keeps its direction in Arabic', (tester) async {
      expect(await _mirrors(tester, icon, TextDirection.rtl), isFalse);
    });
  }
}
