import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/gallery/gallery_view.dart';

import '../../support/pump_app.dart';

Future<void> _loadFonts() async {
  final cairo = FontLoader('Cairo');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    cairo.addFont(rootBundle.load('assets/fonts/Cairo-$weight.ttf'));
  }
  await cairo.load();
  await (FontLoader(
    'Lucide',
  )..addFont(rootBundle.load('assets/fonts/Lucide.ttf'))).load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  for (final size in const [Size(390, 844), Size(320, 640)]) {
    for (final scale in const [1.0, 1.3]) {
      for (final locale in testLocales) {
        testWidgets(
          'renders at ${size.width.toInt()} wide, ${scale}x text, ${locale.languageCode}',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);

            await tester.pumpWidget(
              testApp(
                const GalleryView(),
                locale: locale,
                framed: false,
                textScale: scale,
              ),
            );
            await tester.pump(const Duration(milliseconds: 300));

            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  testWidgets('switches its own locale without the app', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(testApp(const GalleryView(), framed: false));

    await tester.tap(find.text('En'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      Directionality.of(tester.element(find.text('Buttons'))),
      TextDirection.ltr,
    );
  });
}
