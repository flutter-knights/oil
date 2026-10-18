import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../constants/locale_info.dart';
import '../../utils/whatsapp.dart';
import '../../widgets/custom_snackbar.dart';

const _channel = MethodChannel('com.flutterknights.oil/whatsapp');

Future<void> sendOnWhatsapp(
  BuildContext context, {
  required Future<Uint8List> pdf,
  required String fileName,
  required String text,
  String? phone,
}) async {
  final error = context.l10n.genericError;
  try {
    final bytes = await pdf;
    final directory = Directory(
      '${(await getTemporaryDirectory()).path}/whatsapp',
    );
    await directory.create(recursive: true);
    final file = File('${directory.path}/$fileName');
    await file.writeAsBytes(bytes);
    if (!await _sendFile(file.path, text, whatsappNumber(phone))) {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/pdf')],
          text: text,
        ),
      );
    }
  } catch (_) {
    if (context.mounted) {
      CustomSnackBar.showError(context, message: error);
    }
  }
}

Future<bool> _sendFile(String path, String text, String? phone) async {
  try {
    return await _channel.invokeMethod<bool>('sendFile', {
          'path': path,
          'text': text,
          'phone': phone,
        }) ??
        false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
