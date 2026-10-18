import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/presentation/utils/whatsapp_sending.dart';

import '../../../support/export.dart';
import '../../../support/pump_app.dart';
import '../../../support/whatsapp.dart';

const _genericError = 'حصلت مشكلة، حاول تاني';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> tapSend(
    WidgetTester tester, {
    required Future<Uint8List> pdf,
    String fileName = 'فاتورة 1065.pdf',
    String text = 'مرحبا',
    String? phone = '01012345678',
  }) async {
    await tester.pumpWidget(
      launcherApp(
        (context) => sendOnWhatsapp(
          context,
          pdf: pdf,
          fileName: fileName,
          text: text,
          phone: phone,
        ),
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.pump();
  }

  Future<void> drain(WidgetTester tester) async {
    for (var round = 0; round < 40; round++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
  }

  testWidgets('a true reply sends one file to the channel and shares nothing', (
    tester,
  ) async {
    final shares = mockShare();
    final sends = mockWhatsapp();

    await tapSend(
      tester,
      pdf: Future.value(Uint8List.fromList([1, 2, 3])),
      text: 'أهلًا',
      phone: '01012345678',
    );
    await settleShare(tester, sends);

    expect(sends, hasLength(1));
    expect(sends.single.method, 'sendFile');
    final args = sends.single.arguments as Map;
    expect(args['path'], endsWith('/whatsapp/فاتورة 1065.pdf'));
    expect(args['text'], 'أهلًا');
    expect(args['phone'], '201012345678');
    expect(File(args['path'] as String).readAsBytesSync(), [1, 2, 3]);
    expect(shares, isEmpty);
  });

  testWidgets('a dash phone sends no jid', (tester) async {
    mockShare();
    final sends = mockWhatsapp();

    await tapSend(
      tester,
      pdf: Future.value(Uint8List.fromList([1])),
      phone: '-',
    );
    await settleShare(tester, sends);

    expect((sends.single.arguments as Map)['phone'], isNull);
  });

  testWidgets('a null phone sends no jid', (tester) async {
    mockShare();
    final sends = mockWhatsapp();

    await tapSend(
      tester,
      pdf: Future.value(Uint8List.fromList([1])),
      phone: null,
    );
    await settleShare(tester, sends);

    expect((sends.single.arguments as Map)['phone'], isNull);
  });

  for (final (name, mock) in [
    ('a false reply', () => mockWhatsapp(reply: false)),
    (
      'a PlatformException',
      () => mockWhatsapp(error: PlatformException(code: 'x')),
    ),
    ('a missing handler', () => mockWhatsapp(missing: true)),
  ]) {
    testWidgets('$name shares the same file and text', (tester) async {
      final shares = mockShare();
      mock();

      await tapSend(
        tester,
        pdf: Future.value(Uint8List.fromList([9])),
        text: 'أهلًا',
      );
      await settleShare(tester, shares);

      expect(shares, hasLength(1));
      final paths = shares.single.arguments['paths'] as List;
      expect(paths.single, endsWith('/whatsapp/فاتورة 1065.pdf'));
      expect(shares.single.arguments['mimeTypes'], ['application/pdf']);
      expect(shares.single.arguments['text'], 'أهلًا');
    });
  }

  testWidgets('a failing PDF shows the error and calls no channel', (
    tester,
  ) async {
    mockShare();
    final sends = mockWhatsapp();

    final pdf = Completer<Uint8List>();
    await tapSend(tester, pdf: pdf.future);
    pdf.completeError(Exception('boom'));
    await drain(tester);

    expect(find.text(_genericError), findsOneWidget);
    expect(sends, isEmpty);
    await settleSnackBar(tester);
  });

  testWidgets('a share that throws shows the error', (tester) async {
    mockShare(error: PlatformException(code: 'refused'));
    mockWhatsapp(reply: false);

    await tapSend(tester, pdf: Future.value(Uint8List.fromList([1])));
    await drain(tester);

    expect(find.text(_genericError), findsOneWidget);
    await settleSnackBar(tester);
  });

  testWidgets('a second send under the same name overwrites the file', (
    tester,
  ) async {
    mockShare();
    final sends = mockWhatsapp();

    await tapSend(tester, pdf: Future.value(Uint8List.fromList([1, 1])));
    await settleShare(tester, sends);
    sends.clear();
    await tapSend(tester, pdf: Future.value(Uint8List.fromList([2, 2, 2])));
    await settleShare(tester, sends);

    final path = (sends.single.arguments as Map)['path'] as String;
    expect(File(path).readAsBytesSync(), [2, 2, 2]);
  });
}
