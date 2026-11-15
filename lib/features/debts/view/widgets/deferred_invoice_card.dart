import 'package:flutter/material.dart';

import '../../../../app/theme/app_radii.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/card_container.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/metric_tile.dart';
import '../../model/debt_invoice.dart';
import 'debt_text.dart';

class DeferredInvoiceCard extends StatelessWidget {
  final DebtInvoice invoice;
  final DateTime today;
  final VoidCallback onTap;

  const DeferredInvoiceCard({
    super.key,
    required this.invoice,
    required this.today,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final grey = TS.regular12.copyWith(color: scheme.onSurfaceVariant);
    return CardContainer(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AppSpacing.s14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s10,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.start,
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s4,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.invoiceTitle(invoice.id),
                      style: TS.bold15.copyWith(color: scheme.onSurface),
                    ),
                    Text(
                      AppFormat.dayMonthYear(invoice.createdAt, context.locale),
                      style: grey,
                    ),
                  ],
                ),
                Wrap(
                  spacing: AppSpacing.s6,
                  runSpacing: AppSpacing.s4,
                  children: [
                    if (invoice.isOpening)
                      CustomBadge(
                        text: l10n.openingDebt,
                        tone: AppTone.warning,
                      ),
                    if (invoice.plate.isNotEmpty)
                      CustomBadge(
                        text: l10n.plateLabel(AppFormat.isolate(invoice.plate)),
                        tone: AppTone.neutral,
                      ),
                  ],
                ),
              ],
            ),
            Row(
              spacing: AppSpacing.s8,
              children: [
                Expanded(
                  child: MetricTile(
                    style: MetricTileStyle.filled,
                    label: l10n.total,
                    value: AppFormat.money(invoice.total),
                  ),
                ),
                Expanded(
                  child: MetricTile(
                    style: MetricTileStyle.filled,
                    label: l10n.invoicePaid,
                    value: AppFormat.money(invoice.paid),
                    tone: AppTone.success,
                  ),
                ),
                Expanded(
                  child: MetricTile(
                    style: MetricTileStyle.filled,
                    label: l10n.invoiceRemaining,
                    value: AppFormat.money(invoice.remaining),
                    tone: AppTone.danger,
                  ),
                ),
              ],
            ),
            _PaymentProgressBar(
              value: invoice.paid.piasters / invoice.total.piasters,
            ),
            Text(invoice.footer(l10n, context.locale, today), style: grey),
          ],
        ),
      ),
    );
  }
}

class _PaymentProgressBar extends StatelessWidget {
  final double value;

  const _PaymentProgressBar({required this.value});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: LinearProgressIndicator(
        value: value,
        minHeight: 6,
        color: AppTone.success.colors.color,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
    );
  }
}
