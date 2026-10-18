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
    var sent = false;
    try {
      sent =
          await _channel.invokeMethod<bool>('sendFile', {
            'path': file.path,
            'text': text,
            'phone': whatsappNumber(phone),
          }) ??
          false;
    } on PlatformException {
      sent = false;
    } on MissingPluginException {
      sent = false;
    }
    if (!sent) {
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
