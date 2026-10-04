import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/widgets/app_autocomplete_field.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/callout_panel.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_numeric_input.dart';
import '../../../core/widgets/custom_segmented_control.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/custom_text_input.dart';
import '../../../core/widgets/field_label.dart';
import '../../../core/widgets/form_footer.dart';
import '../../../core/widgets/section_card.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../model/sale_mode.dart';
import '../view_model/new_product_cubit.dart';
import '../view_model/new_product_state.dart';
import 'widgets/product_text.dart';

class NewProductView extends StatefulWidget {
  const NewProductView({super.key});

  @override
  State<NewProductView> createState() => _NewProductViewState();
}

class _NewProductViewState extends State<NewProductView> {
  late final Map<ProductField, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<NewProductCubit>();
    _controllers = {
      for (final field in ProductField.values)
        field: TextEditingController(text: cubit.state.input[field]),
    };
    for (final MapEntry(key: field, value: controller)
        in _controllers.entries) {
      controller.addListener(() => cubit.fieldChanged(field, controller.text));
    }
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
    final cubit = context.read<NewProductCubit>();
    return BlocListener<NewProductCubit, NewProductState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case NewProductStatus.saved:
            CustomSnackBar.showSuccess(context, message: l10n.productSaved);
            context.pop();
          case NewProductStatus.reactivated:
            CustomSnackBar.showSuccess(
              context,
              message: l10n.productReactivated,
            );
            context.pop();
          case NewProductStatus.failed:
            CustomSnackBar.showError(
              context,
              message: state.failure?.localized(l10n) ?? l10n.genericError,
            );
          case NewProductStatus.editing || NewProductStatus.inProgress:
            break;
        }
      },
      child: AppScaffold(
        title: l10n.newProduct,
        body: BlocBuilder<NewProductCubit, NewProductState>(
          buildWhen: (previous, current) =>
              previous.input != current.input ||
              previous.saleMode != current.saleMode ||
              previous.errors != current.errors ||
              previous.brands != current.brands ||
              previous.match != current.match,
          builder: (context, state) => SingleChildScrollView(
            padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s12,
              children: [
                if (state.match case final match?)
                  CalloutPanel(
                    tone: AppTone.warning,
                    icon: AppIcons.warning,
                    title: l10n.matchTitle,
                    body: l10n.matchBody(match.identity(l10n)),
                    actions: [
                      CustomElevatedButton(
                        size: ButtonSize.compact,
                        onPressed: cubit.reactivateMatch,
                        child: Text(l10n.reactivateProduct),
                      ),
                      CustomElevatedButton(
                        size: ButtonSize.compact,
                        variant: ButtonVariant.ghost,
                        onPressed: cubit.dismissMatch,
                        child: Text(l10n.notThisOne),
                      ),
                    ],
                  ),
                SectionCard(child: _identity(state, l10n, cubit)),
                SectionCard(child: _stock(state, l10n)),
              ],
            ),
          ),
        ),
        bottomBar: BlocSelector<NewProductCubit, NewProductState, bool>(
          selector: (state) => state.isBusy,
          builder: (context, busy) => FormFooter(
            onPrimary: cubit.submit,
            primaryLabel: l10n.saveProduct,
            isLoading: busy,
          ),
        ),
      ),
    );
  }

  Widget _identity(
    NewProductState state,
    AppLocalizations l10n,
    NewProductCubit cubit,
  ) {
    final brand = (state.input[ProductField.brand] ?? '').trim();
    final grade = (state.input[ProductField.grade] ?? '').trim();
    final litres = double.tryParse(
      (state.input[ProductField.size] ?? '').trim(),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s12,
      children: [
        CustomTextInput(
          label: l10n.productName,
          controller: _controllers[ProductField.name]!,
          isOptional: true,
          hint: brand.isEmpty || grade.isEmpty || litres == null
              ? l10n.autoNameEmpty
              : l10n.autoNameHint(
                  l10n.productAutoName(
                    AppFormat.isolate('$brand $grade'),
                    AppFormat.decimal(litres),
                  ),
                ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.s10,
          children: [
            Expanded(
              child: AppAutocompleteField(
                label: l10n.brand,
                controller: _controllers[ProductField.brand]!,
                isRequired: true,
                optionsBuilder: (query) => state.brands.where(
                  (brand) => AppAutocompleteField.matches(brand, query),
                ),
                displayString: (brand) => brand,
                onSelected: (brand) =>
                    cubit.fieldChanged(ProductField.brand, brand),
                errorText: _error(state, ProductField.brand, l10n),
              ),
            ),
            Expanded(
              child: CustomTextInput(
                label: l10n.grade,
                controller: _controllers[ProductField.grade]!,
                isRequired: true,
                textDirection: TextDirection.ltr,
                errorText: _error(state, ProductField.grade, l10n),
              ),
            ),
            Expanded(
              child: _number(
                state,
                l10n,
                ProductField.size,
                isRequired: true,
                decimal: true,
                suffix: l10n.litreUnit,
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s4,
          children: [
            FieldLabel(label: l10n.saleMode, isRequired: true),
            CustomSegmentedControl(
              selected: state.saleMode,
              segments: [
                (SaleMode.whole, l10n.saleModeWhole),
                (SaleMode.liter, l10n.saleModeLiter),
                (SaleMode.both, l10n.saleModeBoth),
              ],
              onSegmentChanged: cubit.saleModeChanged,
            ),
          ],
        ),
      ],
    );
  }

  Widget _stock(NewProductState state, AppLocalizations l10n) {
    final mode = state.saleMode;
    Widget row(List<Widget> fields) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.s10,
      children: [for (final field in fields) Expanded(child: field)],
    );
    return Column(
      spacing: AppSpacing.s12,
      children: [
        row([
          _number(state, l10n, ProductField.cost, isRequired: true),
          if (mode != SaleMode.liter)
            _number(state, l10n, ProductField.wholePrice, isRequired: true),
          if (mode != SaleMode.whole)
            _number(state, l10n, ProductField.literPrice, isRequired: true),
        ]),
        row([
          _number(state, l10n, ProductField.sealed, isRequired: true),
          if (mode != SaleMode.whole)
            _number(state, l10n, ProductField.loose, decimal: true),
          _number(state, l10n, ProductField.minSealed),
        ]),
      ],
    );
  }

  Widget _number(
    NewProductState state,
    AppLocalizations l10n,
    ProductField field, {
    bool isRequired = false,
    bool decimal = false,
    String? suffix,
  }) {
    return CustomNumericInput(
      label: switch (field) {
        ProductField.size => l10n.size,
        ProductField.cost => l10n.cost,
        ProductField.wholePrice => l10n.wholePrice,
        ProductField.literPrice => l10n.literPrice,
        ProductField.sealed => l10n.sealedQty,
        ProductField.loose => l10n.looseLitres,
        ProductField.minSealed => l10n.minSealed,
        ProductField.name ||
        ProductField.brand ||
        ProductField.grade => throw ArgumentError.value(field),
      },
      controller: _controllers[field]!,
      isRequired: isRequired,
      allowDecimal: decimal,
      suffix: suffix,
      errorText: _error(state, field, l10n),
    );
  }

  String? _error(
    NewProductState state,
    ProductField field,
    AppLocalizations l10n,
  ) => state.errors[field]?.localized(l10n);
}
