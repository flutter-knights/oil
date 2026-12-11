import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _whatsapp = MethodChannel('com.flutterknights.oil/whatsapp');
const _launcher = MethodChannel('plugins.flutter.io/url_launcher');

List<MethodCall> mockLauncher({bool launches = true}) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  messenger.setMockMethodCallHandler(_launcher, (call) async {
    calls.add(call);
    return launches;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(_launcher, null));
  return calls;
}

List<MethodCall> mockWhatsapp({
  FutureOr<bool> reply = true,
  PlatformException? error,
  bool missing = false,
}) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  messenger.setMockMethodCallHandler(
    _whatsapp,
    missing
        ? null
        : (call) async {
            calls.add(call);
            if (error != null) throw error;
            return reply;
          },
  );
  addTearDown(() => messenger.setMockMethodCallHandler(_whatsapp, null));
  return calls;
}
