import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/di/dependency_injection.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/divided_list.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/summary_row.dart';
import '../../model/payment.dart';
import '../../model/statement.dart';
import '../../view_model/void_collection_cubit.dart';
import '../../view_model/void_collection_state.dart';
import 'debt_text.dart';

Future<bool?> showVoidCollectionSheet(
  BuildContext context, {
  required Payment payment,
  required Statement statement,
  required DateTime today,
}) {
  return showAppBottomSheet<bool>(
    context: context,
    enableDrag: false,
    builder: (_) => BlocProvider(
      create: (_) => sl<VoidCollectionCubit>(),
      child: _VoidCollectionSheet(
        payment: payment,
        statement: statement,
        today: today,
      ),
    ),
  );
}

class _VoidCollectionSheet extends StatelessWidget {
  final Payment payment;
  final Statement statement;
  final DateTime today;

  const _VoidCollectionSheet({
    required this.payment,
    required this.statement,
    required this.today,
  });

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
            showHandle: false,
            title: l10n.collectionVoidTitle,
            subtitle: payment.title(l10n, context.locale, today),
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
              secondaryLabel: l10n.goBack,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s12,
              children: [
                DividedList(
                  header: SectionHeader(title: l10n.reopenHeader),
                  children: [
                    for (final row in statement.reopenedBy(payment))
                      _ReopenRow(
                        saleId: row.saleId,
                        owed: row.owed,
                        reopens: row.reopens,
                      ),
                  ],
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
    return MergeSemantics(
      child: AppListTile(
        title: l10n.invoiceTitle(saleId),
        trailing: reopens
            ? CustomBadge(text: l10n.invoiceReopens, tone: AppTone.warning)
            : Text(
                l10n.invoiceKeepsOwing(AppFormat.money(owed)),
                style: TS.regular12.copyWith(
                  color: AppTone.danger.colors.color,
                ),
              ),
      ),
    );
  }
}
