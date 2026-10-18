import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _whatsapp = MethodChannel('com.flutterknights.oil/whatsapp');

List<MethodCall> mockWhatsapp({
  bool reply = true,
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
