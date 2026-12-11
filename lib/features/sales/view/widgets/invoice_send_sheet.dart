import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/divided_list.dart';

Future<bool?> showInvoiceSendSheet(
  BuildContext context, {
  required Money owed,
}) {
  final l10n = context.l10n;
  return showAppBottomSheet<bool>(
    context: context,
    builder: (sheetContext) => AppBottomSheet(
      title: l10n.whatsappSendTitle,
      icon: AppIcons.whatsapp,
      tone: AppTone.success,
      child: DividedList(
        children: [
          AppListTile(
            title: l10n.whatsappInvoiceWithBalance(AppFormat.money(owed)),
            onTap: () => Navigator.of(sheetContext).pop(true),
          ),
          AppListTile(
            title: l10n.whatsappInvoiceOnly,
            onTap: () => Navigator.of(sheetContext).pop(false),
          ),
        ],
      ),
    ),
  );
}
