import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../app/theme/typography_styles.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/barcode_scanning.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/widgets/app_autocomplete_field.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/callout_panel.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_icon_button.dart';
import '../../../core/widgets/custom_numeric_input.dart';
import '../../../core/widgets/custom_segmented_control.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/custom_text_input.dart';
import '../../../core/widgets/field_label.dart';
import '../../../core/widgets/form_footer.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_card.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../model/sale_mode.dart';
import '../view_model/edit_product_cubit.dart';
import '../view_model/edit_product_state.dart';
import '../view_model/new_product_state.dart' show ProductField;
import 'widgets/product_text.dart';

class EditProductView extends StatefulWidget {
  final int id;
  final BarcodeScan scan;

  const EditProductView({super.key, required this.id, this.scan = scanBarcode});

  @override
  State<EditProductView> createState() => _EditProductViewState();
}

class _EditProductViewState extends State<EditProductView> {
  late final Map<ProductField, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<EditProductCubit>();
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
    final cubit = context.read<EditProductCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<EditProductCubit, EditProductState>(
          listenWhen: (previous, current) => previous.status != current.status,
          listener: (context, state) {
            switch (state.status) {
              case EditProductStatus.saved:
                CustomSnackBar.showSuccess(context, message: l10n.changesSaved);
                context.pop();
              case EditProductStatus.reactivated:
                CustomSnackBar.showSuccess(
                  context,
                  message: l10n.productReactivated,
                );
                context.pop();
              case EditProductStatus.failed:
                if (state.product != null) {
                  CustomSnackBar.showError(
                    context,
                    message:
                        state.failure?.localized(l10n) ?? l10n.genericError,
                  );
                }
              default:
                break;
            }
          },
        ),
        BlocListener<EditProductCubit, EditProductState>(
          listenWhen: (previous, current) =>
              previous.initial != current.initial,
          listener: (context, state) => _seed(state),
        ),
      ],
      child: AppScaffold(
        title: l10n.editProductTitle,
        body: BlocBuilder<EditProductCubit, EditProductState>(
          buildWhen: (previous, current) =>
              previous.status != current.status ||
              previous.product != current.product ||
              previous.input != current.input ||
              previous.errors != current.errors,
          builder: (context, state) {
            if (state.status == EditProductStatus.loading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.product == null) {
              return ScrollableCenter(
                child: CustomErrorView(
                  message: l10n.genericError,
                  onRetry: () => cubit.load(widget.id),
                ),
              );
            }
            return _form(state, l10n, cubit);
          },
        ),
        bottomBar: BlocBuilder<EditProductCubit, EditProductState>(
          buildWhen: (previous, current) =>
              previous.isDirty != current.isDirty ||
              previous.isBusy != current.isBusy ||
              (previous.product == null) != (current.product == null),
          builder: (context, state) => state.product == null
              ? const SizedBox.shrink()
              : FormFooter(
                  onPrimary: state.isDirty ? cubit.submit : null,
                  primaryLabel: l10n.saveChanges,
                  isLoading: state.isBusy,
                ),
        ),
      ),
    );
  }

  void _seed(EditProductState state) {
    state.initial.forEach((field, value) {
      final controller = _controllers[field]!;
      if (controller.text == value) return;
      controller.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    });
  }

  Widget _form(
    EditProductState state,
    AppLocalizations l10n,
    EditProductCubit cubit,
  ) {
    final product = state.product!;
    final scheme = context.colorScheme;
    final named = state.usedOil || state.byPiece;
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s12,
        children: [
          if (state.isStopped)
            CalloutPanel(
              tone: AppTone.warning,
              icon: AppIcons.warning,
              title: l10n.editStoppedTitle,
              body: l10n.editStoppedBody,
              actions: [
                CustomElevatedButton(
                  size: ButtonSize.compact,
                  onPressed: state.isBusy ? null : cubit.reactivate,
                  child: Text(l10n.reactivateProduct),
                ),
              ],
            ),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s12,
              children: [
                CustomTextInput(
                  label: l10n.productName,
                  controller: _controllers[ProductField.name]!,
                  isOptional: !named,
                  isRequired: named,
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
                if (state.shows(ProductField.brand))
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
                            (brand) =>
                                AppAutocompleteField.matches(brand, query),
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
                    ],
                  ),
                if (state.shows(ProductField.size))
                  CustomNumericInput(
                    label: l10n.size,
                    controller: _controllers[ProductField.size]!,
                    enabled: state.usedOil,
                    allowDecimal: true,
                    suffix: l10n.litreUnit,
                    helper: state.usedOil ? null : l10n.lockedByHistory,
                    errorText: _error(state, ProductField.size, l10n),
                  ),
                if (state.shows(ProductField.brand))
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.s4,
                    children: [
                      FieldLabel(label: l10n.saleMode),
                      CustomSegmentedControl(
                        selected: state.saleMode,
                        enabled: false,
                        segments: [
                          (SaleMode.whole, l10n.saleModeWhole),
                          (SaleMode.liter, l10n.saleModeLiter),
                          (SaleMode.both, l10n.saleModeBoth),
                        ],
                        onSegmentChanged: (_) {},
                      ),
                      Text(
                        l10n.lockedByHistory,
                        style: TS.regular11.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s12,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.s10,
                  children: [
                    if (state.shows(ProductField.wholePrice))
                      Expanded(
                        child: CustomNumericInput(
                          label: !state.byPiece
                              ? l10n.wholePrice
                              : state.usedOil
                              ? l10n.piecePrice
                              : l10n.averagePrice,
                          controller: _controllers[ProductField.wholePrice]!,
                          isRequired: true,
                          allowDecimal: false,
                          errorText: _error(
                            state,
                            ProductField.wholePrice,
                            l10n,
                          ),
                        ),
                      ),
                    if (state.shows(ProductField.literPrice))
                      Expanded(
                        child: CustomNumericInput(
                          label: l10n.literPrice,
                          controller: _controllers[ProductField.literPrice]!,
                          isRequired: true,
                          allowDecimal: false,
                          errorText: _error(
                            state,
                            ProductField.literPrice,
                            l10n,
                          ),
                        ),
                      ),
                  ],
                ),
                if (state.shows(ProductField.minSealed))
                  CustomNumericInput(
                    label: l10n.minSealed,
                    controller: _controllers[ProductField.minSealed]!,
                    allowDecimal: false,
                    errorText: _error(state, ProductField.minSealed, l10n),
                  ),
                if (!state.usedOil)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.s2,
                    children: [
                      Text(
                        product.stockLine(l10n),
                        style: TS.medium12.copyWith(color: scheme.onSurface),
                      ),
                      Text(
                        l10n.stockEditHint,
                        style: TS.regular11.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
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

  String? _error(
    EditProductState state,
    ProductField field,
    AppLocalizations l10n,
  ) => state.errors[field]?.localized(l10n);
}
