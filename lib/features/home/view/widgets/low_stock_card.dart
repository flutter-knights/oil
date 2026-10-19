import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/custom_elevated_button.dart';
import '../../../../core/widgets/divided_list.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../products/model/product.dart';
import '../../../products/view/widgets/product_text.dart';

class LowStockCard extends StatelessWidget {
  final List<Product> products;
  final VoidCallback onViewAll;
  final void Function(Product product)? onTapProduct;

  const LowStockCard({
    super.key,
    required this.products,
    required this.onViewAll,
    this.onTapProduct,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    return DividedList(
      header: SectionHeader(
        title: l10n.lowStockHeader,
        badge: CustomBadge(text: '${products.length}', tone: AppTone.danger),
        trailing: CustomElevatedButton(
          variant: ButtonVariant.text,
          size: ButtonSize.compact,
          onPressed: onViewAll,
          child: Text(l10n.viewAll),
        ),
      ),
      children: [
        for (final product in products)
          MergeSemantics(
            child: AppListTile(
              title: product.sizedTitle(l10n),
              onTap: onTapProduct == null ? null : () => onTapProduct!(product),
              meta: Text(
                product.stockLine(l10n),
                style: TS.regular12.copyWith(
                  color: product.isNegative
                      ? AppTone.danger.colors.color
                      : scheme.onSurfaceVariant,
                ),
              ),
              trailing: product.isNegative
                  ? CustomBadge(
                      text: l10n.lowStockNegative,
                      tone: AppTone.danger,
                      solid: true,
                    )
                  : CustomBadge(
                      text: l10n.lowStockMin(product.minSealed),
                      tone: AppTone.danger,
                    ),
            ),
          ),
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            vertical: AppSpacing.s10,
          ),
          child: Text(
            l10n.lowStockFooter,
            style: TS.regular11.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}
