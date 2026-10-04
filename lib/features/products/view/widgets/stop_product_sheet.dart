import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../model/product.dart';
import 'product_text.dart';

Future<bool?> showStopProductSheet(BuildContext context, Product product) {
  final l10n = context.l10n;
  return showAppBottomSheet<bool>(
    context: context,
    builder: (sheetContext) => AppBottomSheet(
      title: l10n.stopProductTitle,
      subtitle: product.title(l10n),
      icon: AppIcons.warning,
      tone: AppTone.warning,
      footer: FormFooter(
        decorated: false,
        onPrimary: () => Navigator.of(sheetContext).pop(true),
        primaryLabel: l10n.stopProduct,
        onSecondary: () => Navigator.of(sheetContext).pop(false),
        secondaryLabel: l10n.cancel,
      ),
      child: Text(l10n.stopProductBody),
    ),
  );
}
