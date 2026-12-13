import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/di/dependency_injection.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/divided_list.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../../core/widgets/summary_row.dart';
import '../../model/supplier_account.dart';
import '../../model/supplier_invoice.dart';
import '../../model/supplier_payment.dart';
import '../../view_model/void_supplier_cubit.dart';
import '../../view_model/void_supplier_state.dart';
import 'supplier_text.dart';

Future<bool?> showVoidSupplierInvoiceSheet(
  BuildContext context, {
  required SupplierAccount account,
  required SupplierInvoice invoice,
  required DateTime today,
}) => _showVoidSheet(
  context,
  _VoidSupplierInvoiceSheet(account: account, invoice: invoice, today: today),
);

Future<bool?> showVoidSupplierPaymentSheet(
  BuildContext context, {
  required SupplierAccount account,
  required SupplierPayment payment,
  required DateTime today,
}) => _showVoidSheet(
  context,
  _VoidSupplierPaymentSheet(account: account, payment: payment, today: today),
);

Future<bool?> _showVoidSheet(BuildContext context, Widget sheet) {
  return showAppBottomSheet<bool>(
    context: context,
    enableDrag: false,
    builder: (_) =>
        BlocProvider(create: (_) => sl<VoidSupplierCubit>(), child: sheet),
  );
}

class _VoidSupplierFrame extends StatelessWidget {
  final String title;
  final IconData icon;
  final String primaryLabel;
  final void Function(VoidSupplierCubit cubit) onConfirm;
  final Widget child;

  const _VoidSupplierFrame({
    required this.title,
    required this.icon,
    required this.primaryLabel,
    required this.onConfirm,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<VoidSupplierCubit>();
    return BlocListener<VoidSupplierCubit, VoidSupplierState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case VoidSupplierStatus.voided:
            Navigator.of(context).pop(true);
          case VoidSupplierStatus.failed:
            CustomSnackBar.showError(
              context,
              message: state.failure?.localized(l10n) ?? l10n.genericError,
            );
          case VoidSupplierStatus.confirm || VoidSupplierStatus.inProgress:
            break;
        }
      },
      child: BlocSelector<VoidSupplierCubit, VoidSupplierState, bool>(
        selector: (state) => state.isBusy,
        builder: (context, isBusy) => PopScope(
          canPop: !isBusy,
          child: AppBottomSheet(
            showHandle: false,
            title: title,
            icon: icon,
            tone: AppTone.danger,
            footer: FormFooter(
              decorated: false,
              primaryTone: AppTone.danger,
              onPrimary: () => onConfirm(cubit),
              primaryLabel: primaryLabel,
              isLoading: isBusy,
              onSecondary: isBusy
                  ? null
                  : () => Navigator.of(context).pop(false),
              secondaryLabel: l10n.goBack,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _VoidSupplierInvoiceSheet extends StatelessWidget {
  final SupplierAccount account;
  final SupplierInvoice invoice;
  final DateTime today;

  const _VoidSupplierInvoiceSheet({
    required this.account,
    required this.invoice,
    required this.today,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.locale;
    final undone = account.voidOf(invoice);
    final day = supplierDay(
      invoice.createdAt,
      locale,
      today: today,
      withYear: invoice.isOpening,
    );
    final scheme = context.colorScheme;
    final style = TS.regular13.copyWith(color: scheme.onSurfaceVariant);
    return _VoidSupplierFrame(
      title: invoice.isOpening
          ? l10n.voidSupplierOpeningTitle
          : l10n.voidSupplierInvoiceTitle(day),
      icon: AppIcons.delete,
      primaryLabel: l10n.voidSupplierInvoice,
      onConfirm: (cubit) => cubit.voidInvoice(invoice.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s12,
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s2,
              children: [
                Text(day, style: TS.semi14.copyWith(color: scheme.onSurface)),
                Text(
                  l10n.supplierTotalOf(AppFormat.money(invoice.total)),
                  style: style,
                ),
                Text(
                  l10n.supplierPaidOf(
                    AppFormat.money(invoice.paid),
                    AppFormat.money(invoice.total),
                  ),
                  style: style,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s8,
            children: [
              Text(l10n.voidSupplierInvoiceKept, style: style),
              if (!undone.paidNow.isZero)
                Text(
                  l10n.voidSupplierPaidNow(AppFormat.money(undone.paidNow)),
                  style: style,
                ),
              for (final payment in undone.payments)
                Text(
                  l10n.voidSupplierPaymentWhole(
                    supplierDay(payment.createdAt, locale, today: today),
                    AppFormat.money(payment.amount),
                  ),
                  style: style,
                ),
              for (final share in undone.reopened)
                Text(
                  share.isOpening
                      ? l10n.voidSupplierReopensOpening(
                          AppFormat.money(share.amount),
                        )
                      : l10n.voidSupplierReopens(
                          supplierDay(share.invoiceAt, locale, today: today),
                          AppFormat.money(share.amount),
                        ),
                  style: style,
                ),
            ],
          ),
          SummaryRow(
            label: l10n.supplierAfterVoid,
            amount: undone.after,
            tone: AppTone.danger,
          ),
        ],
      ),
    );
  }
}

class _VoidSupplierPaymentSheet extends StatelessWidget {
  final SupplierAccount account;
  final SupplierPayment payment;
  final DateTime today;

  const _VoidSupplierPaymentSheet({
    required this.account,
    required this.payment,
    required this.today,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.locale;
    return _VoidSupplierFrame(
      title: l10n.voidSupplierPaymentTitle,
      icon: AppIcons.restore,
      primaryLabel: l10n.voidSupplierPaymentTitle,
      onConfirm: (cubit) => cubit.voidPayment(payment.id),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s12,
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s2,
              children: [
                Text(
                  supplierDay(payment.createdAt, locale, today: today),
                  style: TS.regular13.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
                MoneyText(payment.amount),
              ],
            ),
          ),
          DividedList(
            children: [
              for (final row in account.reopenedBy(payment))
                MergeSemantics(
                  child: AppListTile(
                    title: supplierInvoiceName(
                      l10n,
                      locale,
                      day: row.share.invoiceAt,
                      isOpening: row.share.isOpening,
                      today: today,
                    ),
                    badge: row.reopens
                        ? CustomBadge(
                            text: l10n.invoiceReopens,
                            tone: AppTone.danger,
                          )
                        : CustomBadge(
                            text: l10n.invoiceKeepsOwing(
                              AppFormat.money(row.owed),
                            ),
                            tone: AppTone.neutral,
                          ),
                  ),
                ),
            ],
          ),
          SummaryRow(
            label: l10n.supplierAfterVoid,
            amount: account.remainingWithout(payment),
            tone: AppTone.danger,
          ),
        ],
      ),
    );
  }
}
