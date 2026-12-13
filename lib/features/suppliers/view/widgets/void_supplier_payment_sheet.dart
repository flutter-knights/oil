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
import '../../model/supplier_payment.dart';
import '../../view_model/void_supplier_payment_cubit.dart';
import '../../view_model/void_supplier_state.dart';
import 'supplier_text.dart';

Future<bool?> showVoidSupplierPaymentSheet(
  BuildContext context, {
  required SupplierAccount account,
  required SupplierPayment payment,
  required DateTime today,
}) {
  return showAppBottomSheet<bool>(
    context: context,
    enableDrag: false,
    builder: (_) => BlocProvider(
      create: (_) => sl<VoidSupplierPaymentCubit>(),
      child: _VoidSupplierPaymentSheet(
        account: account,
        payment: payment,
        today: today,
      ),
    ),
  );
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
    final cubit = context.read<VoidSupplierPaymentCubit>();
    return BlocListener<VoidSupplierPaymentCubit, VoidSupplierState>(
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
      child: BlocSelector<VoidSupplierPaymentCubit, VoidSupplierState, bool>(
        selector: (state) => state.isBusy,
        builder: (context, isBusy) => PopScope(
          canPop: !isBusy,
          child: AppBottomSheet(
            showHandle: false,
            title: l10n.voidSupplierPaymentTitle,
            icon: AppIcons.restore,
            tone: AppTone.danger,
            footer: FormFooter(
              decorated: false,
              primaryTone: AppTone.danger,
              onPrimary: () => cubit.confirm(payment.id),
              primaryLabel: l10n.voidSupplierPaymentTitle,
              isLoading: isBusy,
              onSecondary: isBusy
                  ? null
                  : () => Navigator.of(context).pop(false),
              secondaryLabel: l10n.goBack,
            ),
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
          ),
        ),
      ),
    );
  }
}
