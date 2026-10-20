import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/custom_icon_button.dart';
import '../../model/product.dart';
import 'product_text.dart';

class ProductTile extends StatelessWidget {
  final Product product;
  final VoidCallback onMenu;

  const ProductTile({super.key, required this.product, required this.onMenu});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    return AppListTile(
      title: product.title(l10n),
      badge: CustomBadge(text: product.saleModeBadge(l10n), tone: AppTone.info),
      subtitle: product.identity(l10n),
      meta: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: product.usedOil
              ? WrapAlignment.end
              : WrapAlignment.spaceBetween,
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s2,
          children: [
            if (!product.usedOil)
              Text(
                product.stockLine(l10n),
                style: TS.medium12.copyWith(
                  color: product.isNegative
                      ? AppTone.danger.colors.color
                      : scheme.onSurface,
                ),
              ),
            Text(
              product.priceLine(l10n),
              style: TS.regular12.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
      trailing: CustomIconButton(
        icon: AppIcons.menu,
        tooltip: l10n.productActions,
        style: CustomIconButtonStyle.plain,
        onTap: onMenu,
      ),
      onLongPress: onMenu,
    );
  }
}
