import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/presentation/utils/url_launching.dart';

import '../../../support/pump_app.dart';

const _channel = MethodChannel('plugins.flutter.io/url_launcher');
final _dial = Uri(scheme: 'tel', path: '01012345678');

void main() {
  List<MethodCall> stubLauncher(Future<Object?> Function() reply) {
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_channel, (call) {
      calls.add(call);
      return reply();
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
    return calls;
  }

  Future<void> launch(
    WidgetTester tester, {
    Locale locale = AppLocales.arabic,
  }) async {
    await tester.pumpWidget(
      launcherApp(
        (context) => launchExternalUri(context, _dial),
        label: 'اتصال',
        locale: locale,
      ),
    );
    await tester.tap(find.text('اتصال'));
    await tester.pumpAndSettle();
  }

  testWidgets('hands the dialer the number outside the app', (tester) async {
    final calls = stubLauncher(() async => true);

    await launch(tester);

    expect(calls, hasLength(1));
    expect(calls.single.method, 'launch');
    expect(
      calls.single.arguments,
      allOf(
        containsPair('url', 'tel:01012345678'),
        containsPair('useWebView', false),
        containsPair('universalLinksOnly', false),
      ),
    );
    expect(find.text('حصلت مشكلة، حاول تاني'), findsNothing);
  });

  testWidgets('a refused launch shows the generic error', (tester) async {
    stubLauncher(() async => false);

    await launch(tester);

    expect(find.text('حصلت مشكلة، حاول تاني'), findsOneWidget);
    await settleSnackBar(tester);
  });

  testWidgets('no app to dial with shows the generic error', (tester) async {
    stubLauncher(
      () async => throw PlatformException(code: 'ACTIVITY_NOT_FOUND'),
    );

    await launch(tester, locale: AppLocales.english);

    expect(find.text('Something went wrong. Try again.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await settleSnackBar(tester);
  });

  testWidgets('a screen closed before the answer shows nothing', (
    tester,
  ) async {
    final answer = Completer<Object?>();
    stubLauncher(() => answer.future);

    await launch(tester);
    await tester.pumpWidget(testApp(const SizedBox()));
    answer.complete(false);
    await tester.pumpAndSettle();

    expect(find.text('حصلت مشكلة، حاول تاني'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
