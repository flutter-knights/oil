import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/di/dependency_injection.dart';
import '../../../../core/error/field_error.dart';
import '../../../../core/presentation/utils/barcode_scanning.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/digits_input_formatter.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/app_autocomplete_field.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/custom_elevated_button.dart';
import '../../../../core/widgets/custom_icon_button.dart';
import '../../../../core/widgets/custom_numeric_input.dart';
import '../../../../core/widgets/custom_segmented_control.dart';
import '../../../../core/widgets/field_label.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../../../core/widgets/quantity_stepper.dart';
import '../../../../core/widgets/summary_row.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../products/model/product.dart';
import '../../../products/view/widgets/product_text.dart';
import '../../model/line_unit.dart';
import '../../model/sale_line.dart';
import '../../view_model/sale_line_cubit.dart';
import '../../view_model/sale_line_state.dart';
import 'struck_price.dart';

sealed class SaleLineResult extends Equatable {
  const SaleLineResult();

  @override
  List<Object?> get props => const [];
}

final class LineSaved extends SaleLineResult {
  final SaleLine line;

  const LineSaved(this.line);

  @override
  List<Object?> get props => [line];
}

final class LineRemoved extends SaleLineResult {
  const LineRemoved();
}

Future<SaleLineResult?> showSaleLineSheet(
  BuildContext context, {
  required List<Product> products,
  required List<SaleLine> earlierLines,
  SaleLine? initial,
  bool editing = false,
  BarcodeScan scan = scanBarcode,
}) {
  return showAppBottomSheet<SaleLineResult>(
    context: context,
    builder: (sheetContext) => BlocProvider(
      create: (_) => sl<SaleLineCubit>()
        ..start(
          products: products,
          earlierLines: earlierLines,
          initial: initial,
        ),
      child: _SaleLineSheet(
        editing: editing,
        productText: initial?.product.sizedTitle(sheetContext.l10n) ?? '',
        scan: scan,
      ),
    ),
  );
}

class _SaleLineSheet extends StatefulWidget {
  final bool editing;
  final String productText;
  final BarcodeScan scan;

  const _SaleLineSheet({
    required this.editing,
    required this.productText,
    required this.scan,
  });

  @override
  State<_SaleLineSheet> createState() => _SaleLineSheetState();
}

class _SaleLineSheetState extends State<_SaleLineSheet> {
  late final TextEditingController _product;
  late final TextEditingController _price;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<SaleLineCubit>();
    _product = TextEditingController(text: widget.productText)
      ..addListener(_productEdited);
    _price = TextEditingController(
      text: DigitsInputFormatter.grouped(cubit.state.price),
    )..addListener(() => cubit.priceChanged(_price.text));
  }

  @override
  void dispose() {
    _product.dispose();
    _price.dispose();
    super.dispose();
  }

  void _productEdited() {
    final cubit = context.read<SaleLineCubit>();
    final picked = cubit.state.product;
    if (picked != null && _product.text != picked.sizedTitle(context.l10n)) {
      cubit.productCleared();
    }
  }

  Future<void> _scanBarcode() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final code = await widget.scan(context);
    if (code == null || !mounted) return;
    context.read<SaleLineCubit>().barcodeScanned(code);
  }

  void _writeProduct(BuildContext context, SaleLineState state) {
    final text = state.product?.sizedTitle(context.l10n);
    if (text == null || _product.text == text) return;
    _product.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _writePrice(BuildContext context, SaleLineState state) {
    final text = DigitsInputFormatter.grouped(state.price);
    if (_price.text == text) return;
    _price.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<SaleLineCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<SaleLineCubit, SaleLineState>(
          listenWhen: (previous, current) => previous.price != current.price,
          listener: _writePrice,
        ),
        BlocListener<SaleLineCubit, SaleLineState>(
          listenWhen: (previous, current) =>
              previous.product != current.product,
          listener: _writeProduct,
        ),
        BlocListener<SaleLineCubit, SaleLineState>(
          listenWhen: (previous, current) => previous.result != current.result,
          listener: (context, state) {
            final line = state.result;
            if (line != null) Navigator.of(context).pop(LineSaved(line));
          },
        ),
      ],
      child: BlocBuilder<SaleLineCubit, SaleLineState>(
        buildWhen: (previous, current) =>
            previous.product != current.product ||
            previous.unit != current.unit ||
            previous.count != current.count ||
            previous.price != current.price ||
            previous.errors != current.errors,
        builder: (context, state) => AppBottomSheet(
          title: widget.editing ? l10n.saleLineEdit : l10n.saleLineAddTitle,
          footer: FormFooter(
            decorated: false,
            onPrimary: cubit.submit,
            primaryLabel: widget.editing ? l10n.saveEdit : l10n.saleLineSubmit,
            onSecondary: widget.editing
                ? () => Navigator.of(context).pop(const LineRemoved())
                : null,
            secondaryLabel: widget.editing ? l10n.delete : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s16,
            children: [
              _picker(state, l10n, cubit),
              _quantity(state, l10n, cubit),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.s8,
                children: [
                  _priceField(state, l10n),
                  ?_priceHint(state, l10n, cubit),
                ],
              ),
              _summary(state, l10n),
            ],
          ),
        ),
      ),
    );
  }

  Widget _picker(
    SaleLineState state,
    AppLocalizations l10n,
    SaleLineCubit cubit,
  ) {
    final picked = state.product;
    return AppAutocompleteField(
      label: l10n.saleLineProduct,
      controller: _product,
      isRequired: true,
      prefix: const Icon(AppIcons.search),
      suffix: picked == null
          ? CustomIconButton(
              icon: AppIcons.scanBarcode,
              tooltip: l10n.scanBarcode,
              style: CustomIconButtonStyle.plain,
              onTap: _scanBarcode,
            )
          : CustomIconButton(
              icon: AppIcons.close,
              tooltip: l10n.clear,
              style: CustomIconButtonStyle.plain,
              onTap: _product.clear,
            ),
      helper: picked == null || picked.usedOil
          ? null
          : l10n.saleLineAvailable(picked.stockLine(l10n, state.available)),
      errorText: state.errors[SaleLineField.product]?.localized(l10n),
      optionsBuilder: (query) => query == cubit.state.product?.sizedTitle(l10n)
          ? const <Product>[]
          : state.products.where(
              (option) =>
                  option.barcode == query.trim() ||
                  AppAutocompleteField.matches(option.sizedTitle(l10n), query),
            ),
      displayString: (option) => option.sizedTitle(l10n),
      onSelected: cubit.productSelected,
      onSubmitted: cubit.searchSubmitted,
    );
  }

  Widget _quantity(
    SaleLineState state,
    AppLocalizations l10n,
    SaleLineCubit cubit,
  ) {
    final picked = state.product;
    final stepper = _labelled(
      l10n.saleLineQuantity,
      QuantityStepper(
        semanticLabel: picked?.sizedTitle(l10n) ?? l10n.saleLineQuantity,
        value: state.count,
        min: state.unit.minCount,
        framed: true,
        format: state.unit == LineUnit.liter ? _litres : null,
        onChanged: cubit.qtyChanged,
      ),
    );
    if (picked == null || state.units.length < 2) return stepper;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.s10,
      children: [
        Expanded(
          child: _labelled(
            l10n.saleLineUnit,
            CustomSegmentedControl(
              selected: state.unit,
              segments: [
                (
                  LineUnit.whole,
                  switch (picked.noun) {
                    UnitNoun.bottle => l10n.saleLineBottle,
                    UnitNoun.jerrycan => l10n.saleLineJerrycan,
                    UnitNoun.piece => l10n.saleLinePiece,
                  },
                ),
                (LineUnit.liter, l10n.saleLineLitre),
              ],
              onSegmentChanged: cubit.unitChanged,
            ),
          ),
        ),
        Expanded(child: stepper),
      ],
    );
  }

  Widget _labelled(String label, Widget control) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s4,
      children: [
        FieldLabel(label: label),
        control,
      ],
    );
  }

  Widget _priceField(SaleLineState state, AppLocalizations l10n) {
    return CustomNumericInput(
      label: switch (state.unit) {
        LineUnit.whole => switch (state.product?.noun) {
          UnitNoun.bottle => l10n.saleLineBottlePrice,
          UnitNoun.piece => l10n.piecePrice,
          UnitNoun.jerrycan || null => l10n.wholePrice,
        },
        LineUnit.liter => l10n.literPrice,
      },
      controller: _price,
      allowDecimal: false,
      emphasized: true,
      suffix: l10n.currencySymbol,
      errorText: switch ((state.errors[SaleLineField.price], state.line)) {
        (FieldError.priceBelowCost, final line?) => l10n.fieldPriceBelowCostOf(
          AppFormat.money(line.unitCost),
        ),
        (final error, _) => error?.localized(l10n),
      },
    );
  }

  Widget? _priceHint(
    SaleLineState state,
    AppLocalizations l10n,
    SaleLineCubit cubit,
  ) {
    final line = state.line;
    if (line == null || line.unitPrice == line.listPrice) return null;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.s8,
      runSpacing: AppSpacing.s4,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s6,
          children: [
            Text(
              l10n.saleLineListPrice,
              style: TS.regular13.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            StruckPrice(amount: line.listPrice),
            CustomElevatedButton(
              variant: ButtonVariant.text,
              size: ButtonSize.compact,
              onPressed: cubit.resetPrice,
              child: Text(l10n.saleLineResetPrice),
            ),
          ],
        ),
        if (line.discount.piasters > 0)
          CustomBadge(text: _discount(line, l10n), tone: AppTone.success),
      ],
    );
  }

  Widget _summary(SaleLineState state, AppLocalizations l10n) {
    final line = state.line;
    final saving = line == null ? Money.zero : line.listTotal - line.total;
    return SummaryRow(
      label: l10n.saleLineTotal,
      amount: line?.total ?? Money.zero,
      badge: saving.piasters > 0
          ? CustomBadge(
              text: l10n.saleLineSaving(AppFormat.money(saving)),
              tone: AppTone.success,
            )
          : null,
    );
  }
}

String _litres(int count) =>
    AppFormat.decimal(LineUnit.liter.qty(count) / 1000);

String _discount(SaleLine line, AppLocalizations l10n) {
  final amount = AppFormat.money(line.discount);
  return switch (line.unit) {
    LineUnit.whole => switch (line.product.noun) {
      UnitNoun.bottle => l10n.saleLineDiscountBottle(amount),
      UnitNoun.jerrycan => l10n.saleLineDiscountJerrycan(amount),
      UnitNoun.piece => l10n.saleLineDiscountPiece(amount),
    },
    LineUnit.liter => l10n.saleLineDiscountLitre(amount),
  };
}
