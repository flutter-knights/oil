import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/presentation/utils/barcode_scanning.dart';
import 'package:oil/core/widgets/app_bottom_sheet.dart';

import '../../../support/pump_app.dart';

const _method = MethodChannel('dev.steenbakker.mobile_scanner/scanner/method');
const _events = [
  EventChannel('dev.steenbakker.mobile_scanner/scanner/event'),
  EventChannel('dev.steenbakker.mobile_scanner/scanner/deviceOrientation'),
];

void main() {
  late List<String> calls;
  late int authorization;
  late bool returned;
  String? result;

  setUpAll(loadAppFonts);

  setUp(() {
    calls = [];
    authorization = 2;
    returned = false;
    result = null;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_method, (call) async {
      calls.add(call.method);
      return switch (call.method) {
        'state' => authorization,
        'request' => false,
        'start' => throw PlatformException(
          code: 'MOBILE_SCANNER_NO_CAMERA_ERROR',
        ),
        _ => null,
      };
    });
    for (final channel in _events) {
      messenger.setMockStreamHandler(
        channel,
        MockStreamHandler.inline(onListen: (_, _) {}),
      );
    }
  });

  Future<void> open(
    WidgetTester tester, {
    Locale locale = AppLocales.arabic,
  }) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showAppBottomSheet<void>(
                  context: context,
                  builder: (sheetContext) => TextButton(
                    onPressed: () async {
                      result = await scanBarcode(sheetContext);
                      returned = true;
                    },
                    child: const Text('scan'),
                  ),
                ),
                child: const Text('sheet'),
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(testRouterApp(router, locale: locale));
    await tester.tap(find.text('sheet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('scan'));
    await tester.pumpAndSettle();
  }

  MobileScanner scanner(WidgetTester tester) =>
      tester.widget<MobileScanner>(find.byType(MobileScanner));

  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';
    final deniedBody = find.text(
      arabic
          ? 'اسمح للبرنامج يستخدم الكاميرا من إعدادات الموبايل، أو اكتب الباركود بإيدك'
          : "Allow the app to use the camera in the phone's settings, or type the barcode",
    );

    testWidgets('a refused camera says why and hands back to typing, '
        '${locale.languageCode}', (tester) async {
      await open(tester, locale: locale);

      expect(calls, containsAllInOrder(['state', 'request']));
      expect(calls, isNot(contains('start')));
      expect(
        find.text(arabic ? 'امسح الباركود' : 'Scan barcode'),
        findsOneWidget,
      );
      expect(
        find.text(
          arabic
              ? 'وجّه الكاميرا على الباركود'
              : 'Point the camera at the barcode',
        ),
        findsOneWidget,
      );
      expect(
        find.text(arabic ? 'مفيش إذن للكاميرا' : 'No camera access'),
        findsOneWidget,
      );
      expect(deniedBody, findsOneWidget);
      expect(
        find.byTooltip(arabic ? 'شغّل الفلاش' : 'Turn on the flash'),
        findsNothing,
      );
      await expectMeetsGuidelines(tester);

      await tester.tap(find.text(arabic ? 'اكتبه بإيدك' : 'Type it instead'));
      await tester.pumpAndSettle();

      expect((returned, result), (true, null));
      expect(find.byType(MobileScanner), findsNothing);
      expect(find.text('scan'), findsOneWidget);
    });

    testWidgets(
      'a camera that fails to start says so, ${locale.languageCode}',
      (tester) async {
        authorization = 1;
        await open(tester, locale: locale);

        expect(calls, contains('start'));
        expect(
          find.text(arabic ? 'الكاميرا مش شغالة' : "The camera isn't working"),
          findsOneWidget,
        );
        expect(
          find.text(arabic ? 'مفيش إذن للكاميرا' : 'No camera access'),
          findsNothing,
        );
        expect(deniedBody, findsNothing);
        expect(
          find.text(arabic ? 'اكتبه بإيدك' : 'Type it instead'),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets('back and Android back close the scanner, not the sheet', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.byTooltip('رجوع'));
    await tester.pumpAndSettle();

    expect((returned, result), (true, null));
    expect(find.text('scan'), findsOneWidget);

    returned = false;
    await tester.tap(find.text('scan'));
    await tester.pumpAndSettle();
    expect(find.byType(MobileScanner), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect((returned, result), (true, null));
    expect(find.byType(MobileScanner), findsNothing);
    expect(find.text('scan'), findsOneWidget);
  });

  for (final (way, back) in [
    ('back', (WidgetTester tester) => tester.tap(find.byTooltip('رجوع'))),
    ('Android back', (WidgetTester tester) => tester.binding.handlePopRoute()),
  ]) {
    testWidgets('a code read while $way closes the scanner leaves the sheet', (
      tester,
    ) async {
      await open(tester);
      final onDetect = scanner(tester).onDetect!;

      await back(tester);
      await tester.pump();
      onDetect(
        const BarcodeCapture(barcodes: [Barcode(rawValue: '6221234567890')]),
      );
      await tester.pumpAndSettle();

      expect((returned, result), (true, null));
      expect(find.text('scan'), findsOneWidget);
    });
  }

  testWidgets('the first code read comes back trimmed, once', (tester) async {
    await open(tester);
    final onDetect = scanner(tester).onDetect!;

    onDetect(
      const BarcodeCapture(barcodes: [Barcode(rawValue: ' 6221234567890 ')]),
    );
    onDetect(const BarcodeCapture(barcodes: [Barcode(rawValue: '999')]));
    await tester.pumpAndSettle();

    expect((returned, result), (true, '6221234567890'));
    expect(find.text('scan'), findsOneWidget);
  });

  testWidgets('blank, missing and empty reads keep scanning', (tester) async {
    await open(tester);
    final onDetect = scanner(tester).onDetect!;

    onDetect(const BarcodeCapture());
    onDetect(
      const BarcodeCapture(
        barcodes: [
          Barcode(rawValue: '  '),
          Barcode(),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(returned, isFalse);
    expect(find.byType(MobileScanner), findsOneWidget);

    onDetect(
      const BarcodeCapture(
        barcodes: [
          Barcode(),
          Barcode(rawValue: '6221234567890'),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect((returned, result), (true, '6221234567890'));
  });

  testWidgets('the torch shows only on a camera that has one', (tester) async {
    await open(tester);
    final controller = scanner(tester).controller!;
    expect(find.byTooltip('شغّل الفلاش'), findsNothing);

    controller.value = controller.value.copyWith(torchState: TorchState.off);
    await tester.pump();
    expect(find.byTooltip('شغّل الفلاش'), findsOneWidget);

    controller.value = controller.value.copyWith(torchState: TorchState.on);
    await tester.pump();
    expect(find.byTooltip('اقفل الفلاش'), findsOneWidget);
    expect(find.byTooltip('شغّل الفلاش'), findsNothing);
  });

  testWidgets('only linear codes are read, so a can\'s QR code never wins', (
    tester,
  ) async {
    await open(tester);

    expect(scanner(tester).controller!.formats, [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
      BarcodeFormat.code128,
      BarcodeFormat.code39,
      BarcodeFormat.code93,
      BarcodeFormat.codabar,
      BarcodeFormat.itf14,
    ]);
  });
}
