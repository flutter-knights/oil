import 'package:flutter/services.dart';
import 'package:flutter_native_contact_picker/flutter_native_contact_picker.dart';

import '../../utils/contact_phone.dart';

typedef PhonePick = Future<String?> Function();

Future<String?> pickContactPhone() async {
  try {
    final contact = await FlutterNativeContactPicker().selectPhoneNumber();
    final raw =
        contact?.selectedPhoneNumber ?? contact?.phoneNumbers?.firstOrNull;
    return raw == null ? null : contactPhone(raw);
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  }
}
