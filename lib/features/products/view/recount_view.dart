import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../app/theme/typography_styles.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/utils/digits_input_formatter.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_numeric_input.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/form_footer.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../model/product.dart';
import '../view_model/recount_cubit.dart';
import '../view_model/recount_state.dart';
import 'widgets/product_text.dart';

class RecountView extends StatefulWidget {
  final int id;

  const RecountView({super.key, required this.id});

  @override
  State<RecountView> createState() => _RecountViewState();
}

class _RecountViewState extends State<RecountView> {
  late final Map<RecountField, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<RecountCubit>();
    _controllers = {
      for (final field in RecountField.values)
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
    final cubit = context.read<RecountCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<RecountCubit, RecountState>(
          listenWhen: (previous, current) =>
              previous.product != current.product,
          listener: (context, state) => _seed(state),
        ),
        BlocListener<RecountCubit, RecountState>(
          listenWhen: (previous, current) => previous.status != current.status,
          listener: (context, state) async {
            switch (state.status) {
              case RecountStatus.saved:
                CustomSnackBar.showSuccess(context, message: l10n.recountSaved);
                context.pop();
              case RecountStatus.failed:
                if (state.product != null) {
                  CustomSnackBar.showError(
                    context,
                    message:
                        state.failure?.localized(l10n) ?? l10n.genericError,
                  );
                }
              case RecountStatus.confirmLargeDelta:
                await _confirm(context, state, l10n, cubit);
              default:
                break;
            }
          },
        ),
      ],
      child: AppScaffold(
        title: l10n.recountTitle,
        body: BlocBuilder<RecountCubit, RecountState>(
          buildWhen: (previous, current) =>
              previous.status != current.status ||
              previous.product != current.product ||
              previous.errors != current.errors,
          builder: (context, state) {
            final product = state.product;
            return switch (state.status) {
              RecountStatus.loading => const Center(
                child: CircularProgressIndicator(),
              ),
              _ when product == null => ScrollableCenter(
                child: CustomErrorView(
                  message: state.status == RecountStatus.notFound
                      ? l10n.restockNotFound
                      : (state.failure?.localized(l10n) ?? l10n.genericError),
                  onRetry: () => cubit.load(widget.id),
                ),
              ),
              _ => _form(state, product, l10n),
            };
          },
        ),
        bottomBar: BlocBuilder<RecountCubit, RecountState>(
          buildWhen: (previous, current) =>
              previous.isBusy != current.isBusy ||
              previous.hasChange != current.hasChange ||
              previous.isInvalid != current.isInvalid ||
              (previous.product == null) != (current.product == null),
          builder: (context, state) => state.product == null
              ? const SizedBox.shrink()
              : FormFooter(
                  onPrimary: state.hasChange || state.isInvalid
                      ? cubit.submit
                      : null,
                  primaryLabel: l10n.recountSave,
                  isLoading: state.isBusy,
                ),
        ),
      ),
    );
  }

  void _seed(RecountState state) {
    state.input.forEach((field, value) {
      final controller = _controllers[field]!;
      final text = field == RecountField.sealed
          ? DigitsInputFormatter.grouped(value)
          : value;
      if (controller.text == text) return;
      controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    });
  }

  Future<void> _confirm(
    BuildContext context,
    RecountState state,
    AppLocalizations l10n,
    RecountCubit cubit,
  ) async {
    final product = state.product!;
    final confirmed = await showAppBottomSheet<bool>(
      context: context,
      builder: (sheetContext) => AppBottomSheet(
        title: l10n.recountConfirmTitle,
        icon: AppIcons.warning,
        tone: AppTone.warning,
        footer: FormFooter(
          decorated: false,
          onPrimary: () => Navigator.of(sheetContext).pop(true),
          primaryLabel: l10n.recountSave,
          primaryTone: AppTone.warning,
          onSecondary: () => Navigator.of(sheetContext).pop(false),
          secondaryLabel: l10n.recountConfirmReview,
        ),
        child: Text(
          l10n.recountConfirmBody(
            product.stockLine(l10n),
            product.stockLine(l10n, state.after),
          ),
        ),
      ),
    );
    if (!context.mounted) return;
    if (confirmed == true) {
      cubit.submit(confirmed: true);
    } else {
      cubit.cancelConfirmation();
    }
  }

  Widget _form(RecountState state, Product product, AppLocalizations l10n) {
    final scheme = context.colorScheme;
    return SingleChildScrollView(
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
                Text(product.sizedTitle(l10n), style: TS.semi14),
                SectionHeader(title: l10n.recountActual),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.s10,
                  children: [
                    Expanded(
                      child: CustomNumericInput(
                        label: product.byPiece
                            ? l10n.pieceCount
                            : l10n.sealedQty,
                        controller: _controllers[RecountField.sealed]!,
                        allowDecimal: false,
                        errorText: state.errors[RecountField.sealed]?.localized(
                          l10n,
                        ),
                      ),
                    ),
                    if (state.showsLoose)
                      Expanded(
                        child: CustomNumericInput(
                          label: l10n.looseLitres,
                          controller: _controllers[RecountField.loose]!,
                          allowDecimal: true,
                          errorText: state.errors[RecountField.loose]
                              ?.localized(l10n),
                        ),
                      ),
                  ],
                ),
                Text(
                  l10n.recountHelp,
                  style: TS.regular11.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          _preview(product, l10n),
        ],
      ),
    );
  }

  Widget _preview(Product product, AppLocalizations l10n) {
    final scheme = context.colorScheme;
    return BlocSelector<RecountCubit, RecountState, (StockLevel, bool)>(
      selector: (state) => (state.after, state.hasChange || state.isInvalid),
      builder: (context, selected) {
        final (after, hasChange) = selected;
        return SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s8,
            children: [
              _line(l10n.recountCurrent, product.stockLine(l10n), scheme),
              _line(
                l10n.afterRecount,
                product.stockLine(l10n, after),
                scheme,
                strong: true,
              ),
              if (!hasChange)
                Text(
                  l10n.recountNoChange,
                  style: TS.regular11.copyWith(color: scheme.onSurfaceVariant),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _line(
    String label,
    String value,
    ColorScheme scheme, {
    bool strong = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TS.regular12.copyWith(color: scheme.onSurfaceVariant),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: strong ? TS.semi14 : TS.regular13,
          ),
        ),
      ],
    );
  }
}
