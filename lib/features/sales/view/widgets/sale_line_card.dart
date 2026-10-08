import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_radii.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/custom_icon_button.dart';
import '../../../products/view/widgets/product_text.dart';
import '../../model/sale_line.dart';
import '../../model/stock.dart';
import 'sale_text.dart';
import 'struck_price.dart';

class SaleLineCard extends StatelessWidget {
  final SaleLine line;
  final Shortage? shortage;
  final VoidCallback onEdit;

  const SaleLineCard({
    super.key,
    required this.line,
    this.shortage,
    required this.onEdit,
  });

  static const _oneRowWidth = 300.0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final danger = AppTone.danger.colors;
    final short = shortage;
    final details = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.s4,
      children: [
        Text(
          line.product.sizedTitle(l10n),
          style: TS.semi14.copyWith(color: scheme.onSurface),
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s6,
          runSpacing: AppSpacing.s4,
          children: [
            Text(
              line.quantityText(l10n),
              style: TS.regular13.copyWith(color: scheme.onSurfaceVariant),
            ),
            if (line.discount.piasters > 0) ...[
              StruckPrice(amount: line.listPrice),
              CustomBadge(
                text: l10n.saleLineDiscount(AppFormat.money(line.discount)),
                tone: AppTone.success,
              ),
            ],
          ],
        ),
        if (short != null)
          Text(
            shortageNote(l10n, short),
            style: TS.regular12.copyWith(color: danger.color),
          ),
      ],
    );
    final end = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.s8,
      children: [
        Text(
          AppFormat.money(line.total),
          style: TS.bold15.copyWith(color: scheme.onSurface),
        ),
        CustomIconButton(
          icon: AppIcons.edit,
          tooltip: l10n.saleLineEdit,
          style: CustomIconButtonStyle.outlined,
          tone: AppTone.info,
          onTap: onEdit,
        ),
      ],
    );
    return MergeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) => DecoratedBox(
          decoration: BoxDecoration(
            color: short == null ? scheme.surface : danger.container,
            border: short == null ? null : Border.all(color: danger.border),
            borderRadius: BorderRadius.circular(AppRadii.button),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(AppSpacing.s12),
            child: constraints.maxWidth < _oneRowWidth
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.s4,
                    children: [
                      details,
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: end,
                      ),
                    ],
                  )
                : Row(
                    spacing: AppSpacing.s8,
                    children: [
                      Expanded(child: details),
                      end,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
