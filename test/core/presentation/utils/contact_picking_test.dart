import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/presentation/utils/contact_picking.dart';

const _channel = MethodChannel('flutter_native_contact_picker');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  List<MethodCall> stubPicker(Future<Object?> Function() reply) {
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

  test('the picked number comes back cleaned', () async {
    final calls = stubPicker(
      () async => {
        'fullName': 'أحمد',
        'phoneNumbers': ['+20 101 234 5678'],
        'selectedPhoneNumber': '+20 101 234 5678',
      },
    );

    expect(await pickContactPhone(), '01012345678');
    expect(calls.single.method, 'selectPhoneNumber');
  });

  test('a contact without a selected number gives its first', () async {
    stubPicker(
      () async => {
        'fullName': 'أحمد',
        'phoneNumbers': ['٠١٠١٢٣٤٥٦٧٨', '01112345678'],
      },
    );

    expect(await pickContactPhone(), '01012345678');
  });

  test('a closed picker gives nothing', () async {
    stubPicker(() async => null);

    expect(await pickContactPhone(), isNull);
  });

  test('a contact with no digits gives nothing', () async {
    stubPicker(
      () async => {
        'fullName': 'أحمد',
        'phoneNumbers': [' - '],
        'selectedPhoneNumber': ' - ',
      },
    );

    expect(await pickContactPhone(), isNull);
  });

  test('a platform error gives nothing', () async {
    stubPicker(() async => throw PlatformException(code: 'multiple_requests'));

    expect(await pickContactPhone(), isNull);
  });

  test('a missing plugin gives nothing', () async {
    expect(await pickContactPhone(), isNull);
  });
}
