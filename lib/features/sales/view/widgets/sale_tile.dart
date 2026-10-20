import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/money_text.dart';
import '../../model/sale_summary.dart';
import 'sale_text.dart';

class SaleTile extends StatelessWidget {
  final SaleSummary sale;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const SaleTile({super.key, required this.sale, this.onTap, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final paid = sale.paidLine(l10n);
    return AppListTile(
      title: sale.customerName,
      badge: sale.isVoided
          ? CustomBadge(text: l10n.voidedBadge, tone: AppTone.danger)
          : CustomBadge(
              text: sale.badgeLabel(l10n),
              tone: switch (sale.badge) {
                SaleBadge.cash => AppTone.info,
                SaleBadge.debt || SaleBadge.partial => AppTone.warning,
                SaleBadge.paidOff => AppTone.success,
              },
            ),
      subtitle: sale.subtitle(l10n, context.locale),
      meta: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.s2,
        children: [
          if (paid != null)
            Text(
              paid,
              style: TS.medium12.copyWith(color: AppTone.warning.colors.color),
            ),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s2,
              children: [
                Text(
                  sale.linesLabel(l10n),
                  style: TS.regular12.copyWith(color: scheme.onSurfaceVariant),
                ),
                MoneyText(
                  sale.total,
                  inlineStyle: sale.isVoided
                      ? TS.bold14.copyWith(
                          decoration: TextDecoration.lineThrough,
                        )
                      : TS.bold14,
                ),
              ],
            ),
          ),
        ],
      ),
      onTap: onTap,
      onLongPress: sale.isVoided ? null : onLongPress,
      showChevron: false,
    );
  }
}
