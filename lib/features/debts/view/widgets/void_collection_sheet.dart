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
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../../../core/widgets/summary_row.dart';
import '../../model/payment.dart';
import '../../model/statement.dart';
import '../../view_model/void_collection_cubit.dart';
import '../../view_model/void_collection_state.dart';

Future<bool?> showVoidCollectionSheet(
  BuildContext context, {
  required Payment payment,
  required Statement statement,
}) {
  return showAppBottomSheet<bool>(
    context: context,
    builder: (_) => BlocProvider(
      create: (_) => sl<VoidCollectionCubit>(),
      child: _VoidCollectionSheet(payment: payment, statement: statement),
    ),
  );
}

class _VoidCollectionSheet extends StatelessWidget {
  final Payment payment;
  final Statement statement;

  const _VoidCollectionSheet({required this.payment, required this.statement});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<VoidCollectionCubit>();
    return BlocListener<VoidCollectionCubit, VoidCollectionState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case VoidCollectionStatus.voided:
            Navigator.of(context).pop(true);
          case VoidCollectionStatus.failed:
            CustomSnackBar.showError(
              context,
              message: state.failure?.localized(l10n) ?? l10n.genericError,
            );
          case VoidCollectionStatus.confirm || VoidCollectionStatus.inProgress:
            break;
        }
      },
      child: BlocSelector<VoidCollectionCubit, VoidCollectionState, bool>(
        selector: (state) => state.isBusy,
        builder: (context, isBusy) => PopScope(
          canPop: !isBusy,
          child: AppBottomSheet(
            title: l10n.collectionVoidTitle,
            subtitle:
                '${AppFormat.money(payment.amount)} ${l10n.currencySymbol}',
            icon: AppIcons.restore,
            tone: AppTone.danger,
            footer: FormFooter(
              decorated: false,
              primaryTone: AppTone.danger,
              onPrimary: () => cubit.confirm(payment.id),
              primaryLabel: l10n.collectionVoidConfirm,
              isLoading: isBusy,
              onSecondary: isBusy
                  ? null
                  : () => Navigator.of(context).pop(false),
              secondaryLabel: l10n.cancel,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s12,
              children: [
                Text(
                  l10n.reopenHeader,
                  style: TS.medium12.copyWith(
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
                for (final row in statement.reopenedBy(payment))
                  _ReopenRow(
                    saleId: row.saleId,
                    owed: row.owed,
                    reopens: row.reopens,
                  ),
                SummaryRow(
                  label: l10n.owesAfterVoid,
                  amount: statement.remainingWithout(payment),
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

class _ReopenRow extends StatelessWidget {
  final int saleId;
  final Money owed;
  final bool reopens;

  const _ReopenRow({
    required this.saleId,
    required this.owed,
    required this.reopens,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          l10n.invoiceTitle(saleId),
          style: TS.regular13.copyWith(color: context.colorScheme.onSurface),
        ),
        reopens
            ? CustomBadge(text: l10n.invoiceReopens, tone: AppTone.warning)
            : Text(
                l10n.invoiceKeepsOwing(AppFormat.money(owed)),
                style: TS.medium12.copyWith(color: AppTone.danger.colors.color),
              ),
      ],
    );
  }
}
