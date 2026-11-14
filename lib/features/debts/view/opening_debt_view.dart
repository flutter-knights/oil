import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../app/theme/typography_styles.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/contact_picking.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/widgets/app_autocomplete_field.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/choice_chips.dart';
import '../../../core/widgets/contact_phone_button.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_numeric_input.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/custom_text_input.dart';
import '../../../core/widgets/field_label.dart';
import '../../../core/widgets/form_footer.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_card.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../view_model/opening_debt_cubit.dart';
import '../view_model/opening_debt_state.dart';

class OpeningDebtView extends StatefulWidget {
  final PhonePick pickPhone;

  const OpeningDebtView({super.key, this.pickPhone = pickContactPhone});

  @override
  State<OpeningDebtView> createState() => _OpeningDebtViewState();
}

class _OpeningDebtViewState extends State<OpeningDebtView> {
  late final Map<OpeningDebtField, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<OpeningDebtCubit>();
    _controllers = {
      for (final field in OpeningDebtField.values)
        field: TextEditingController(text: cubit.state.input[field])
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<OpeningDebtCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<OpeningDebtCubit, OpeningDebtState>(
          listenWhen: (previous, current) => previous.status != current.status,
          listener: (context, state) {
            switch (state.status) {
              case OpeningDebtStatus.saved:
                CustomSnackBar.showSuccess(
                  context,
                  message: l10n.openingDebtSaved,
                );
                context.pushReplacement(
                  AppRoutes.customerStatementPath,
                  extra: state.savedCustomerId,
                );
              case OpeningDebtStatus.failed:
                CustomSnackBar.showError(
                  context,
                  message: state.failure?.localized(l10n) ?? l10n.genericError,
                );
              default:
                break;
            }
          },
        ),
        BlocListener<OpeningDebtCubit, OpeningDebtState>(
          listenWhen: (previous, current) =>
              previous.input[OpeningDebtField.phone] !=
              current.input[OpeningDebtField.phone],
          listener: (context, state) {
            final text = state.input[OpeningDebtField.phone] ?? '';
            final controller = _controllers[OpeningDebtField.phone]!;
            if (controller.text == text) return;
            controller.value = TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length),
            );
          },
        ),
      ],
      child: BlocBuilder<OpeningDebtCubit, OpeningDebtState>(
        buildWhen: (previous, current) => previous.status != current.status,
        builder: (context, state) => AppScaffold(
          title: l10n.openingDebtTitle,
          body: switch (state.status) {
            OpeningDebtStatus.loading => const Center(
              child: CircularProgressIndicator(),
            ),
            OpeningDebtStatus.loadFailed => ScrollableCenter(
              child: CustomErrorView(
                message: state.failure?.localized(l10n) ?? l10n.genericError,
                onRetry: cubit.start,
              ),
            ),
            _ => _form(l10n, cubit),
          },
          bottomBar: switch (state.status) {
            OpeningDebtStatus.loading || OpeningDebtStatus.loadFailed => null,
            _ => FormFooter(
              onPrimary: cubit.submit,
              primaryLabel: l10n.save,
              isLoading: state.isBusy,
            ),
          },
        ),
      ),
    );
  }

  Widget _form(AppLocalizations l10n, OpeningDebtCubit cubit) {
    return BlocBuilder<OpeningDebtCubit, OpeningDebtState>(
      buildWhen: (previous, current) =>
          previous.input != current.input ||
          previous.owedSince != current.owedSince ||
          previous.errors != current.errors,
      builder: (context, state) => SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s12,
          children: [
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.s12,
                children: [
                  AppAutocompleteField(
                    label: l10n.newSaleCustomer,
                    controller: _controllers[OpeningDebtField.customerName]!,
                    isRequired: true,
                    prefix: const Icon(AppIcons.customers),
                    optionsBuilder: (query) => state.customers.where(
                      (customer) =>
                          AppAutocompleteField.matches(customer.name, query),
                    ),
                    displayString: (customer) => customer.name,
                    onSelected: (customer) => cubit.fieldChanged(
                      OpeningDebtField.customerName,
                      customer.name,
                    ),
                    errorText: _error(
                      state,
                      OpeningDebtField.customerName,
                      l10n,
                    ),
                  ),
                  CustomTextInput(
                    label: l10n.newSalePhone,
                    controller: _controllers[OpeningDebtField.phone]!,
                    isOptional: true,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    inputFormatters: [DigitsInputFormatter.asciiDigits],
                    suffix: ContactPhoneButton(
                      controller: _controllers[OpeningDebtField.phone]!,
                      pick: widget.pickPhone,
                    ),
                  ),
                  AppAutocompleteField(
                    key: ValueKey(state.match?.id),
                    label: l10n.newSalePlate,
                    controller: _controllers[OpeningDebtField.plate]!,
                    isOptional: true,
                    optionsBuilder: (query) =>
                        (state.match?.plates ?? <String>[]).where(
                          (plate) => AppAutocompleteField.matches(plate, query),
                        ),
                    displayString: (plate) => plate,
                    onSelected: (_) {},
                  ),
                  if (state.match?.plates case final plates?
                      when plates.isNotEmpty)
                    ChoiceChips(
                      label: l10n.newSaleEarlierPlates,
                      options: [for (final plate in plates) (plate, plate)],
                      selected: state.text(OpeningDebtField.plate),
                      onSelected: (plate) =>
                          _controllers[OpeningDebtField.plate]!.text = plate,
                    ),
                ],
              ),
            ),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.s12,
                children: [
                  CustomNumericInput(
                    label: l10n.openingDebtAmount,
                    controller: _controllers[OpeningDebtField.amount]!,
                    isRequired: true,
                    allowDecimal: false,
                    emphasized: true,
                    suffix: l10n.currencySymbol,
                    errorText: _error(state, OpeningDebtField.amount, l10n),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.s4,
                    children: [
                      FieldLabel(label: l10n.openingDebtSince),
                      CustomElevatedButton(
                        variant: ButtonVariant.tonal,
                        tone: AppTone.neutral,
                        icon: AppIcons.calendar,
                        onPressed: () => _pickDate(context, cubit, state),
                        child: Text(
                          AppFormat.date(state.owedSince, context.locale),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    l10n.openingDebtHint,
                    style: TS.regular12.copyWith(
                      color: context.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate(
    BuildContext context,
    OpeningDebtCubit cubit,
    OpeningDebtState state,
  ) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: state.owedSince,
      firstDate: DateTime(2000),
      lastDate: cubit.today,
      helpText: context.l10n.openingDebtSince,
    );
    if (picked != null) cubit.owedSinceChanged(picked);
  }

  String? _error(
    OpeningDebtState state,
    OpeningDebtField field,
    AppLocalizations l10n,
  ) => state.errors[field]?.localized(l10n);
}
