import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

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
  final copied = context.l10n.whatsappCaptionCopied;
  try {
    final bytes = await pdf;
    final directory = Directory(
      '${(await getTemporaryDirectory()).path}/whatsapp',
    );
    await directory.create(recursive: true);
    final file = File('${directory.path}/$fileName');
    await file.writeAsBytes(bytes);
    await Clipboard.setData(ClipboardData(text: text)).catchError((_) {});
    if (context.mounted) {
      CustomSnackBar.showSuccess(
        context,
        message: copied,
        duration: const Duration(seconds: 8),
      );
    }
    if (!await _invoke('sendFile', {
      'path': file.path,
      'text': text,
      'phone': whatsappNumber(phone),
    })) {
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

Future<bool> sendTextOnWhatsapp(
  BuildContext context, {
  required String text,
  String? phone,
}) async {
  final error = context.l10n.genericError;
  final number = whatsappNumber(phone);
  var opened = await _invoke('sendText', {'text': text, 'phone': number});
  if (!opened) {
    opened = await launchUrl(
      Uri.parse(
        'https://wa.me/${number ?? ''}?text=${Uri.encodeComponent(text)}',
      ),
      mode: LaunchMode.externalApplication,
    ).catchError((_) => false);
  }
  if (!opened && context.mounted) {
    CustomSnackBar.showError(context, message: error);
  }
  return opened;
}

Future<bool> _invoke(String method, Map<String, Object?> args) async {
  try {
    return await _channel.invokeMethod<bool>(method, args) ?? false;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
