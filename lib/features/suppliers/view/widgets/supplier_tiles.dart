import 'package:flutter/material.dart';

import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/money_text.dart';
import '../../model/supplier_invoice.dart';
import '../../model/supplier_payment.dart';
import 'supplier_text.dart';

class SupplierInvoiceTile extends StatelessWidget {
  final SupplierInvoice invoice;
  final DateTime today;
  final VoidCallback? onTap;

  const SupplierInvoiceTile({
    super.key,
    required this.invoice,
    required this.today,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final open = invoice.remaining.piasters > 0;
    return AppListTile(
      title: !open && invoice.isOpening
          ? l10n.supplierOpeningTitle
          : supplierDay(
              invoice.createdAt,
              context.locale,
              today: today,
              withYear: invoice.isOpening,
            ),
      subtitle: !open
          ? l10n.supplierTotalOf(AppFormat.money(invoice.total))
          : invoice.paid.piasters > 0
          ? l10n.supplierPaidOf(
              AppFormat.money(invoice.paid),
              AppFormat.money(invoice.total),
            )
          : l10n.invoiceNoPayments,
      badge: !open
          ? CustomBadge(text: l10n.saleBadgePaidOff, tone: AppTone.success)
          : invoice.isOpening
          ? CustomBadge(text: l10n.openingDebt, tone: AppTone.neutral)
          : null,
      trailing: open
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  l10n.supplierLeft,
                  style: TS.regular12.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
                MoneyText(
                  invoice.remaining,
                  size: MoneySize.sm,
                  tone: AppTone.danger,
                ),
              ],
            )
          : null,
      onTap: onTap,
      showChevron: false,
    );
  }
}

class SupplierPaymentTile extends StatelessWidget {
  final SupplierPayment payment;
  final DateTime today;
  final VoidCallback? onTap;

  const SupplierPaymentTile({
    super.key,
    required this.payment,
    required this.today,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final languageCode = context.locale;
    final tap = payment.isVoided || payment.withInvoice ? null : onTap;
    final tile = AppListTile(
      title: supplierDay(payment.createdAt, languageCode, today: today),
      subtitle: supplierSharesLine(l10n, languageCode, payment, today: today),
      badge: payment.isVoided
          ? CustomBadge(text: l10n.voidedBadge, tone: AppTone.danger)
          : payment.withInvoice
          ? CustomBadge(text: l10n.supplierWithInvoice, tone: AppTone.info)
          : null,
      trailing: MoneyText(
        payment.amount,
        inlineStyle: TS.bold15.copyWith(
          decoration: payment.isVoided ? TextDecoration.lineThrough : null,
        ),
      ),
      onTap: tap,
      showChevron: false,
    );
    return tap == null ? MergeSemantics(child: tile) : tile;
  }
}
