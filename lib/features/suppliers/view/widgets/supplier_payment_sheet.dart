import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/di/dependency_injection.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/digits_input_formatter.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/choice_chips.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/custom_numeric_input.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/divided_list.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../core/widgets/summary_row.dart';
import '../../model/supplier_account.dart';
import '../../view_model/supplier_payment_cubit.dart';
import '../../view_model/supplier_payment_state.dart';
import 'supplier_text.dart';

Future<bool?> showSupplierPaymentSheet(
  BuildContext context, {
  required SupplierAccount account,
  required DateTime today,
}) {
  return showAppBottomSheet<bool>(
    context: context,
    builder: (_) => BlocProvider(
      create: (_) => sl<SupplierPaymentCubit>()..start(account),
      child: _SupplierPaymentSheet(today: today),
    ),
  );
}

class _SupplierPaymentSheet extends StatefulWidget {
  final DateTime today;

  const _SupplierPaymentSheet({required this.today});

  @override
  State<_SupplierPaymentSheet> createState() => _SupplierPaymentSheetState();
}

class _SupplierPaymentSheetState extends State<_SupplierPaymentSheet> {
  late final TextEditingController _amount;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<SupplierPaymentCubit>();
    _amount = TextEditingController()
      ..addListener(() => cubit.amountChanged(_amount.text));
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<SupplierPaymentCubit>();
    return BlocListener<SupplierPaymentCubit, SupplierPaymentState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case SupplierPaymentStatus.saved:
            Navigator.of(context).pop(true);
          case SupplierPaymentStatus.failed:
            CustomSnackBar.showError(
              context,
              message: state.failure?.localized(l10n) ?? l10n.genericError,
            );
          case SupplierPaymentStatus.editing ||
              SupplierPaymentStatus.inProgress:
            break;
        }
      },
      child: BlocBuilder<SupplierPaymentCubit, SupplierPaymentState>(
        buildWhen: (previous, current) =>
            previous.account != current.account ||
            previous.amount != current.amount ||
            previous.error != current.error ||
            previous.isBusy != current.isBusy,
        builder: (context, state) {
          final account = state.account;
          final remaining = account.remaining;
          final shares = state.shares;
          final remainingById = {
            for (final invoice in account.open) invoice.id: invoice.remaining,
          };
          return AppBottomSheet(
            title: l10n.supplierPay,
            subtitle: l10n.supplierPaymentSubtitle(
              AppFormat.isolate(account.supplier.name),
              AppFormat.money(remaining),
            ),
            footer: FormFooter(
              decorated: false,
              onPrimary: cubit.submit,
              primaryLabel: l10n.confirmSupplierPayment,
              isLoading: state.isBusy,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s12,
              children: [
                CustomNumericInput(
                  label: l10n.amount,
                  controller: _amount,
                  isRequired: true,
                  enabled: !state.isBusy,
                  allowDecimal: false,
                  suffix: l10n.currencySymbol,
                  errorText: state.error?.localized(l10n),
                ),
                ChoiceChips(
                  options: [
                    (remaining, l10n.payAll(AppFormat.money(remaining))),
                  ],
                  selected: state.typed,
                  onSelected: (amount) {
                    if (state.isBusy) return;
                    _amount.text = DigitsInputFormatter.grouped(
                      '${amount.piasters ~/ 100}',
                    );
                  },
                ),
                if (shares.isNotEmpty) ...[
                  DividedList(
                    header: SectionHeader(title: l10n.allocationHeader),
                    children: [
                      for (final share in shares)
                        _ShareTile(
                          title: supplierInvoiceName(
                            l10n,
                            context.locale,
                            day: share.invoiceAt,
                            isOpening: share.isOpening,
                            today: widget.today,
                          ),
                          before: remainingById[share.invoiceId]!,
                          amount: share.amount,
                        ),
                    ],
                  ),
                  SummaryRow(
                    label: l10n.supplierAfterPayment,
                    amount: state.after,
                    tone: AppTone.danger,
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ShareTile extends StatelessWidget {
  final String title;
  final Money before;
  final Money amount;

  const _ShareTile({
    required this.title,
    required this.before,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MergeSemantics(
      child: AppListTile(
        title: title,
        subtitle: l10n.supplierAllocationRemaining(AppFormat.money(before)),
        trailing: MoneyText(amount, size: MoneySize.sm),
        badge: amount == before
            ? CustomBadge(text: l10n.allocationCloses, tone: AppTone.success)
            : CustomBadge(
                text: l10n.allocationLeft(AppFormat.money(before - amount)),
                tone: AppTone.neutral,
              ),
      ),
    );
  }
}
