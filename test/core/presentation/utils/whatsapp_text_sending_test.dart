import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/presentation/utils/whatsapp_sending.dart';

import '../../../support/pump_app.dart';
import '../../../support/whatsapp.dart';

const _launcher = MethodChannel('plugins.flutter.io/url_launcher');
const _genericError = 'حصلت مشكلة، حاول تاني';
const _text = 'أهلًا يا أحمد، معاك محل الجنزوري للزيوت';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  List<MethodCall> stubLauncher({bool launches = true}) {
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_launcher, (call) async {
      calls.add(call);
      return launches;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_launcher, null));
    return calls;
  }

  Future<bool?> tapSend(
    WidgetTester tester, {
    String? phone = '01012345678',
  }) async {
    bool? opened;
    await tester.pumpWidget(
      launcherApp(
        (context) async => opened = await sendTextOnWhatsapp(
          context,
          text: _text,
          phone: phone,
        ),
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    return opened;
  }

  testWidgets(
    'a true reply sends the text to the channel and opens nothing else',
    (tester) async {
      final sends = mockWhatsapp();
      final launches = stubLauncher();

      final opened = await tapSend(tester);

      expect(opened, isTrue);
      expect(sends, hasLength(1));
      expect(sends.single.method, 'sendText');
      expect(sends.single.arguments, {'text': _text, 'phone': '201012345678'});
      expect(launches, isEmpty);
    },
  );

  testWidgets('no phone lets WhatsApp pick the chat', (tester) async {
    final sends = mockWhatsapp();
    stubLauncher();

    await tapSend(tester, phone: null);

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
    testWidgets('$name falls back to a wa.me link with the text', (
      tester,
    ) async {
      mock();
      final launches = stubLauncher();

      final opened = await tapSend(tester);

      expect(opened, isTrue);
      expect(launches, hasLength(1));
      expect(
        (launches.single.arguments as Map)['url'],
        'https://wa.me/201012345678?text=${Uri.encodeComponent(_text)}',
      );
    });
  }

  testWidgets('the link has no number when there is no phone', (tester) async {
    mockWhatsapp(reply: false);
    final launches = stubLauncher();

    await tapSend(tester, phone: null);

    expect(
      (launches.single.arguments as Map)['url'],
      'https://wa.me/?text=${Uri.encodeComponent(_text)}',
    );
  });

  testWidgets('a link nothing opens shows the error and reports false', (
    tester,
  ) async {
    mockWhatsapp(reply: false);
    stubLauncher(launches: false);

    final opened = await tapSend(tester);

    expect(opened, isFalse);
    expect(find.text(_genericError), findsOneWidget);
    await settleSnackBar(tester);
  });
}
