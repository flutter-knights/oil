import 'package:flutter/material.dart';

import '../../../../app/theme/app_radii.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/section_header.dart';
import '../../model/allocation.dart';
import '../../model/debt_invoice.dart';
import 'debt_text.dart';

class PaymentAllocationPreview extends StatelessWidget {
  final List<DebtInvoice> open;
  final List<Allocation> allocations;
  final DateTime today;
  final bool directed;

  const PaymentAllocationPreview({
    super.key,
    required this.open,
    required this.allocations,
    required this.today,
    this.directed = false,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final byId = {for (final invoice in open) invoice.id: invoice};
    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: context.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadii.button),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: directed
                ? l10n.directedAllocationHeader
                : l10n.allocationHeader,
          ),
          for (final (index, allocation) in allocations.indexed) ...[
            if (index > 0) const Divider(),
            _AllocationRow(
              invoice: byId[allocation.saleId]!,
              amount: allocation.amount,
              today: today,
            ),
          ],
        ],
      ),
    );
  }
}

class _AllocationRow extends StatelessWidget {
  final DebtInvoice invoice;
  final Money amount;
  final DateTime today;

  const _AllocationRow({
    required this.invoice,
    required this.amount,
    required this.today,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final left = invoice.remaining - amount;
    return MergeSemantics(
      child: AppListTile(
        title: l10n.invoiceTitle(invoice.id),
        subtitle: invoice.allocationSubtitle(l10n, context.locale, today),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: AppSpacing.s2,
          children: [
            MoneyText(amount, tone: AppTone.success, inlineStyle: TS.bold15),
            if (left.isZero)
              CustomBadge(text: l10n.allocationCloses, tone: AppTone.success)
            else
              Text(
                l10n.allocationLeft(AppFormat.money(left)),
                style: TS.regular12.copyWith(
                  color: AppTone.danger.colors.color,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
