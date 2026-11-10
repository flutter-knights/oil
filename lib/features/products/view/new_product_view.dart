import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/barcode_scanning.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/widgets/app_autocomplete_field.dart';
import '../../../core/widgets/app_list_tile.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/callout_panel.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_icon_button.dart';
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
  final BarcodeScan scan;

  const NewProductView({super.key, this.scan = scanBarcode});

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
    _controllers.forEach(
      (field, controller) => controller.addListener(
        () => cubit.fieldChanged(field, controller.text),
      ),
    );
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
    return MultiBlocListener(
      listeners: [
        BlocListener<NewProductCubit, NewProductState>(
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
        ),
        BlocListener<NewProductCubit, NewProductState>(
          listenWhen: (previous, current) =>
              previous.input[ProductField.minSealed] !=
              current.input[ProductField.minSealed],
          listener: _syncMinSealed,
        ),
      ],
      child: AppScaffold(
        title: l10n.newProduct,
        body: BlocBuilder<NewProductCubit, NewProductState>(
          buildWhen: (previous, current) =>
              previous.input != current.input ||
              previous.saleMode != current.saleMode ||
              previous.errors != current.errors ||
              previous.brands != current.brands ||
              previous.match != current.match ||
              previous.kind != current.kind,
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

  void _syncMinSealed(BuildContext context, NewProductState state) {
    final text = DigitsInputFormatter.grouped(
      state.input[ProductField.minSealed] ?? '',
    );
    final controller = _controllers[ProductField.minSealed]!;
    if (controller.text == text) return;
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _scanBarcode() async {
    final code = await widget.scan(context);
    if (code == null || !mounted) return;
    _controllers[ProductField.barcode]!.value = TextEditingValue(
      text: code,
      selection: TextSelection.collapsed(offset: code.length),
    );
  }

  Widget _identity(
    NewProductState state,
    AppLocalizations l10n,
    NewProductCubit cubit,
  ) {
    final brand = state.text(ProductField.brand);
    final grade = state.text(ProductField.grade);
    final sizeMl = state.sizeMl;
    final oil = state.kind == ProductKind.oil;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s12,
      children: [
        if (state.kind != ProductKind.piece)
          _kindSwitch(
            l10n.usedOil,
            l10n.usedOilHint,
            value: state.usedOil,
            onChanged: (on) =>
                cubit.kindChanged(on ? ProductKind.usedOil : ProductKind.oil),
          ),
        if (!state.usedOil)
          _kindSwitch(
            l10n.byPiece,
            l10n.byPieceHint,
            value: state.byPiece,
            onChanged: (on) =>
                cubit.kindChanged(on ? ProductKind.piece : ProductKind.oil),
          ),
        if (state.usedOil)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s4,
            children: [
              FieldLabel(label: l10n.saleMode, isRequired: true),
              CustomSegmentedControl(
                selected: state.kind,
                segments: [
                  (ProductKind.usedOil, l10n.saleModeContainer),
                  (ProductKind.usedPiece, l10n.saleModePiece),
                ],
                onSegmentChanged: cubit.kindChanged,
              ),
            ],
          ),
        CustomTextInput(
          label: l10n.productName,
          controller: _controllers[ProductField.name]!,
          isRequired: !oil,
          isOptional: oil,
          hint: !oil
              ? null
              : brand.isEmpty || grade.isEmpty || sizeMl == null
              ? l10n.autoNameEmpty
              : l10n.autoNameHint(autoName(l10n, brand, grade, sizeMl)),
          errorText: _error(state, ProductField.name, l10n),
        ),
        if (state.shows(ProductField.barcode))
          CustomTextInput(
            label: l10n.barcode,
            controller: _controllers[ProductField.barcode]!,
            isOptional: true,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            inputFormatters: [DigitsInputFormatter.asciiDigits],
            errorText: _error(state, ProductField.barcode, l10n),
            suffix: CustomIconButton(
              icon: AppIcons.scanBarcode,
              tooltip: l10n.scanBarcode,
              style: CustomIconButtonStyle.plain,
              onTap: _scanBarcode,
            ),
          ),
        if (state.shows(ProductField.size))
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.s10,
            children: [
              if (state.shows(ProductField.brand))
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
              if (state.shows(ProductField.grade))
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
                  l10n.size,
                  isRequired: true,
                  decimal: true,
                  suffix: l10n.litreUnit,
                ),
              ),
            ],
          ),
        if (oil)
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

  Widget _kindSwitch(
    String title,
    String hint, {
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => MergeSemantics(
    child: AppListTile(
      title: title,
      subtitle: hint,
      trailing: Switch(value: value, onChanged: onChanged),
    ),
  );

  Widget _stock(NewProductState state, AppLocalizations l10n) {
    Widget? row(List<Widget> fields) => fields.isEmpty
        ? null
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.s10,
            children: [for (final field in fields) Expanded(child: field)],
          );
    return Column(
      spacing: AppSpacing.s12,
      children: [
        ?row([
          if (state.shows(ProductField.cost))
            _number(
              state,
              l10n,
              ProductField.cost,
              state.byPiece ? l10n.averageCost : l10n.cost,
              isRequired: true,
            ),
          if (state.shows(ProductField.wholePrice))
            _number(state, l10n, ProductField.wholePrice, switch (state.kind) {
              ProductKind.piece => l10n.averagePrice,
              ProductKind.usedPiece => l10n.piecePrice,
              _ => l10n.wholePrice,
            }, isRequired: true),
          if (state.shows(ProductField.literPrice))
            _number(
              state,
              l10n,
              ProductField.literPrice,
              l10n.literPrice,
              isRequired: true,
            ),
        ]),
        ?row([
          if (state.shows(ProductField.sealed))
            _number(
              state,
              l10n,
              ProductField.sealed,
              state.byPiece ? l10n.pieceCount : l10n.sealedQty,
              isRequired: true,
            ),
          if (state.shows(ProductField.loose))
            _number(
              state,
              l10n,
              ProductField.loose,
              l10n.looseLitres,
              decimal: true,
            ),
          if (state.shows(ProductField.minSealed))
            _number(state, l10n, ProductField.minSealed, l10n.minSealed),
        ]),
      ],
    );
  }

  Widget _number(
    NewProductState state,
    AppLocalizations l10n,
    ProductField field,
    String label, {
    bool isRequired = false,
    bool decimal = false,
    String? suffix,
  }) {
    return CustomNumericInput(
      label: label,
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
