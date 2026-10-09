import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../constants/locale_info.dart';
import '../../widgets/custom_snackbar.dart';

Future<void> launchExternalUri(BuildContext context, Uri uri) async {
  final launched = await launchUrl(
    uri,
    mode: LaunchMode.externalApplication,
  ).catchError((_) => false);
  if (launched || !context.mounted) return;
  CustomSnackBar.showError(context, message: context.l10n.genericError);
}
