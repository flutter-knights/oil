import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/di/dependency_injection.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/digits_input_formatter.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/choice_chips.dart';
import '../../../../core/widgets/custom_elevated_button.dart';
import '../../../../core/widgets/custom_numeric_input.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/field_label.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../../../core/widgets/summary_row.dart';
import '../../model/supplier_account.dart';
import '../../view_model/supplier_invoice_cubit.dart';
import '../../view_model/supplier_invoice_state.dart';
import 'supplier_text.dart';

Future<bool?> showSupplierInvoiceSheet(
  BuildContext context, {
  required SupplierAccount account,
}) {
  return showAppBottomSheet<bool>(
    context: context,
    builder: (_) => BlocProvider(
      create: (_) => sl<SupplierInvoiceCubit>()..start(account),
      child: const _SupplierInvoiceSheet(),
    ),
  );
}

class _SupplierInvoiceSheet extends StatefulWidget {
  const _SupplierInvoiceSheet();

  @override
  State<_SupplierInvoiceSheet> createState() => _SupplierInvoiceSheetState();
}

class _SupplierInvoiceSheetState extends State<_SupplierInvoiceSheet> {
  late final Map<SupplierInvoiceField, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<SupplierInvoiceCubit>();
    _controllers = {
      for (final field in SupplierInvoiceField.values)
        field: TextEditingController()
          ..addListener(
            () => cubit.fieldChanged(field, _controllers[field]!.text),
          ),
    };
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDay(SupplierInvoiceCubit cubit) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: cubit.state.day,
      firstDate: DateTime(2000),
      lastDate: cubit.today,
    );
    if (picked != null) cubit.dayChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<SupplierInvoiceCubit>();
    return BlocListener<SupplierInvoiceCubit, SupplierInvoiceState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case SupplierInvoiceStatus.saved:
            Navigator.of(context).pop(true);
          case SupplierInvoiceStatus.failed:
            CustomSnackBar.showError(
              context,
              message: state.failure?.localized(l10n) ?? l10n.genericError,
            );
          case SupplierInvoiceStatus.editing ||
              SupplierInvoiceStatus.inProgress:
            break;
        }
      },
      child: BlocBuilder<SupplierInvoiceCubit, SupplierInvoiceState>(
        buildWhen: (previous, current) =>
            previous.day != current.day ||
            previous.input != current.input ||
            previous.errors != current.errors ||
            previous.isBusy != current.isBusy,
        builder: (context, state) {
          final total = state.total;
          final left = state.left;
          final today = cubit.today;
          final paidNow = _controllers[SupplierInvoiceField.paidNow]!;
          return AppBottomSheet(
            title: l10n.supplierNewInvoice,
            subtitle: state.account.supplier.name,
            footer: FormFooter(
              decorated: false,
              onPrimary: cubit.submit,
              primaryLabel: l10n.saveSupplierInvoice,
              isLoading: state.isBusy,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s12,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.s4,
                  children: [
                    FieldLabel(label: l10n.supplierDayLabel),
                    CustomElevatedButton(
                      variant: ButtonVariant.tonal,
                      tone: AppTone.neutral,
                      size: ButtonSize.xl,
                      icon: AppIcons.calendar,
                      width: double.infinity,
                      onPressed: () => _pickDay(cubit),
                      child: Text(
                        state.day == today
                            ? l10n.supplierToday(
                                AppFormat.dayMonth(state.day, context.locale),
                              )
                            : supplierDay(
                                state.day,
                                context.locale,
                                today: today,
                              ),
                      ),
                    ),
                  ],
                ),
                CustomNumericInput(
                  label: l10n.supplierInvoiceTotal,
                  controller: _controllers[SupplierInvoiceField.total]!,
                  isRequired: true,
                  enabled: !state.isBusy,
                  allowDecimal: false,
                  suffix: l10n.currencySymbol,
                  errorText: state.errors[SupplierInvoiceField.total]
                      ?.localized(l10n),
                ),
                CustomNumericInput(
                  label: l10n.supplierPaidNow,
                  controller: paidNow,
                  enabled: !state.isBusy,
                  allowDecimal: false,
                  suffix: l10n.currencySymbol,
                  helper: l10n.supplierPaidNowHelper,
                  errorText: state.errors[SupplierInvoiceField.paidNow]
                      ?.localized(l10n),
                ),
                if (total != null)
                  ChoiceChips(
                    options: [
                      (total, l10n.supplierPayAll(AppFormat.money(total))),
                    ],
                    selected: state.paidNow,
                    onSelected: (amount) {
                      if (state.isBusy) return;
                      paidNow.text = DigitsInputFormatter.grouped(
                        '${amount.piasters ~/ 100}',
                      );
                    },
                  ),
                if (left != null)
                  SummaryRow(
                    label: l10n.supplierInvoiceLeft,
                    amount: left,
                    tone: AppTone.danger,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
