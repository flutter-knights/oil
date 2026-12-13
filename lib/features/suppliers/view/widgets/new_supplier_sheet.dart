import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/di/dependency_injection.dart';
import '../../../../core/presentation/utils/contact_picking.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/utils/digits_input_formatter.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/contact_phone_button.dart';
import '../../../../core/widgets/custom_elevated_button.dart';
import '../../../../core/widgets/custom_numeric_input.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/custom_text_input.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../view_model/new_supplier_cubit.dart';
import '../../view_model/new_supplier_state.dart';
import 'supplier_text.dart';

Future<int?> showNewSupplierSheet(
  BuildContext context, {
  required List<String> names,
  PhonePick pickPhone = pickContactPhone,
}) {
  return showAppBottomSheet<int>(
    context: context,
    builder: (_) => BlocProvider(
      create: (_) => sl<NewSupplierCubit>()..start(names),
      child: _NewSupplierSheet(pickPhone: pickPhone),
    ),
  );
}

class _NewSupplierSheet extends StatefulWidget {
  final PhonePick pickPhone;

  const _NewSupplierSheet({required this.pickPhone});

  @override
  State<_NewSupplierSheet> createState() => _NewSupplierSheetState();
}

class _NewSupplierSheetState extends State<_NewSupplierSheet> {
  late final Map<NewSupplierField, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<NewSupplierCubit>();
    _controllers = {
      for (final field in NewSupplierField.values)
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

  Future<void> _pickDay(NewSupplierCubit cubit) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: cubit.state.owedSince,
      firstDate: DateTime(2000),
      lastDate: cubit.today,
    );
    if (picked != null) cubit.owedSinceChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<NewSupplierCubit>();
    return BlocListener<NewSupplierCubit, NewSupplierState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case NewSupplierStatus.saved:
            Navigator.of(context).pop(state.savedId);
          case NewSupplierStatus.failed:
            CustomSnackBar.showError(
              context,
              message: state.failure?.localized(l10n) ?? l10n.genericError,
            );
          case NewSupplierStatus.editing || NewSupplierStatus.inProgress:
            break;
        }
      },
      child: BlocBuilder<NewSupplierCubit, NewSupplierState>(
        buildWhen: (previous, current) =>
            previous.errors != current.errors ||
            previous.owedSince != current.owedSince ||
            previous.isBusy != current.isBusy,
        builder: (context, state) => AppBottomSheet(
          title: l10n.newSupplier,
          footer: FormFooter(
            decorated: false,
            onPrimary: cubit.submit,
            primaryLabel: l10n.saveSupplier,
            isLoading: state.isBusy,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s12,
            children: [
              CustomTextInput(
                label: l10n.supplierName,
                controller: _controllers[NewSupplierField.name]!,
                isRequired: true,
                errorText: state.errors[NewSupplierField.name]?.localized(l10n),
              ),
              CustomTextInput(
                label: l10n.supplierPhone,
                controller: _controllers[NewSupplierField.phone]!,
                isOptional: true,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                inputFormatters: [DigitsInputFormatter.asciiDigits],
                suffix: ContactPhoneButton(
                  controller: _controllers[NewSupplierField.phone]!,
                  pick: widget.pickPhone,
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.s8,
                children: [
                  Expanded(
                    child: CustomNumericInput(
                      label: l10n.openingDebt,
                      controller: _controllers[NewSupplierField.opening]!,
                      isOptional: true,
                      allowDecimal: false,
                      suffix: l10n.currencySymbol,
                      helper: l10n.supplierOpeningHelper,
                      errorText: state.errors[NewSupplierField.opening]
                          ?.localized(l10n),
                    ),
                  ),
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.only(
                        top: AppSpacing.s20 + AppSpacing.s4,
                      ),
                      child: CustomElevatedButton(
                        variant: ButtonVariant.tonal,
                        tone: AppTone.neutral,
                        size: ButtonSize.xl,
                        icon: AppIcons.calendar,
                        onPressed: () => _pickDay(cubit),
                        child: Text(
                          l10n.supplierSince(
                            supplierDay(
                              state.owedSince,
                              context.locale,
                              today: cubit.today,
                              withYear: true,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
