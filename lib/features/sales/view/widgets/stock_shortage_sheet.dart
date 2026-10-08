import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../../../core/widgets/metric_tile.dart';
import '../../../products/view/widgets/product_text.dart';
import '../../model/stock.dart';
import 'sale_text.dart';

Future<bool?> showStockShortageSheet(BuildContext context, Shortage shortage) {
  final l10n = context.l10n;
  return showAppBottomSheet<bool>(
    context: context,
    builder: (sheetContext) => AppBottomSheet(
      title: l10n.shortageTitle,
      subtitle: shortage.line.product.sizedTitle(l10n),
      icon: AppIcons.warning,
      tone: AppTone.danger,
      footer: FormFooter(
        decorated: false,
        onPrimary: () => Navigator.of(sheetContext).pop(true),
        primaryLabel: l10n.shortageAddAnyway,
        onSecondary: () => Navigator.of(sheetContext).pop(false),
        secondaryLabel: l10n.shortageEditQuantity,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s14,
        children: [
          Row(
            spacing: AppSpacing.s8,
            children: [
              Expanded(
                child: MetricTile(
                  label: l10n.shortageRequested,
                  value: shortageAmount(l10n, shortage, shortage.requested),
                  style: MetricTileStyle.filled,
                ),
              ),
              Expanded(
                child: MetricTile(
                  label: l10n.shortageAvailable,
                  value: shortageAmount(l10n, shortage, shortage.available),
                  style: MetricTileStyle.filled,
                ),
              ),
              Expanded(
                child: MetricTile(
                  label: l10n.shortageAfter,
                  value: shortageAmount(l10n, shortage, shortage.after),
                  tone: AppTone.danger,
                  style: MetricTileStyle.tinted,
                ),
              ),
            ],
          ),
          Text(
            l10n.shortageBody,
            style: TS.regular13.copyWith(
              color: sheetContext.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    ),
  );
}
