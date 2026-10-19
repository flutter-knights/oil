import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../app/theme/typography_styles.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/utils/digits_input_formatter.dart';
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
import '../view_model/restock_cubit.dart';
import '../view_model/restock_state.dart';
import 'widgets/product_text.dart';

class RestockView extends StatefulWidget {
  final int id;

  const RestockView({super.key, required this.id});

  @override
  State<RestockView> createState() => _RestockViewState();
}

class _RestockViewState extends State<RestockView> {
  late final Map<RestockField, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<RestockCubit>();
    _controllers = {
      for (final field in RestockField.values)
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
    final cubit = context.read<RestockCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<RestockCubit, RestockState>(
          listenWhen: (previous, current) => previous.status != current.status,
          listener: (context, state) {
            switch (state.status) {
              case RestockStatus.saved:
                CustomSnackBar.showSuccess(context, message: l10n.restockSaved);
                context.pop();
              case RestockStatus.failed:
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
        BlocListener<RestockCubit, RestockState>(
          listenWhen: (previous, current) =>
              previous.input[RestockField.cost] !=
              current.input[RestockField.cost],
          listener: _syncCost,
        ),
      ],
      child: AppScaffold(
        title: l10n.restock,
        body: BlocBuilder<RestockCubit, RestockState>(
          buildWhen: (previous, current) =>
              previous.status != current.status ||
              previous.product != current.product ||
              previous.errors != current.errors ||
              previous.quantityError != current.quantityError,
          builder: (context, state) {
            final product = state.product;
            return switch (state.status) {
              RestockStatus.loading => const Center(
                child: CircularProgressIndicator(),
              ),
              _ when product == null => ScrollableCenter(
                child: CustomErrorView(
                  message: state.status == RestockStatus.notFound
                      ? l10n.restockNotFound
                      : (state.failure?.localized(l10n) ?? l10n.genericError),
                  onRetry: () => cubit.load(widget.id),
                ),
              ),
              _ => _form(state, product, l10n),
            };
          },
        ),
        bottomBar: BlocBuilder<RestockCubit, RestockState>(
          buildWhen: (previous, current) =>
              previous.isBusy != current.isBusy ||
              (previous.product == null) != (current.product == null),
          builder: (context, state) => state.product == null
              ? const SizedBox.shrink()
              : FormFooter(
                  onPrimary: cubit.submit,
                  primaryLabel: l10n.restockConfirm,
                  isLoading: state.isBusy,
                ),
        ),
      ),
    );
  }

  Widget _form(RestockState state, Product product, AppLocalizations l10n) {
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
              spacing: AppSpacing.s4,
              children: [
                Text(product.sizedTitle(l10n), style: TS.semi14),
                Text(
                  product.stockLine(l10n),
                  style: TS.regular12.copyWith(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s12,
              children: [
                SectionHeader(title: l10n.restockArrived),
                if (state.quantityError case final error?)
                  Text(
                    error.localized(l10n),
                    style: TS.regular12.copyWith(
                      color: AppTone.danger.colors.color,
                    ),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.s10,
                  children: [
                    Expanded(
                      child: CustomNumericInput(
                        label: l10n.addedSealed,
                        controller: _controllers[RestockField.addedSealed]!,
                        allowDecimal: false,
                        errorText: _error(
                          state,
                          RestockField.addedSealed,
                          l10n,
                        ),
                      ),
                    ),
                    if (state.showsLoose)
                      Expanded(
                        child: CustomNumericInput(
                          label: l10n.looseLitres,
                          controller: _controllers[RestockField.loose]!,
                          allowDecimal: true,
                          errorText: _error(state, RestockField.loose, l10n),
                        ),
                      ),
                  ],
                ),
                CustomNumericInput(
                  label: l10n.restockCostField,
                  controller: _controllers[RestockField.cost]!,
                  isRequired: true,
                  allowDecimal: false,
                  helper: l10n.restockCostHelper,
                  errorText: _error(state, RestockField.cost, l10n),
                ),
              ],
            ),
          ),
          BlocSelector<RestockCubit, RestockState, (int, int)>(
            selector: (state) =>
                (state.addedSealed ?? 0, state.addedLooseMl ?? 0),
            builder: (context, added) {
              final after = (
                sealedQty: product.sealedQty + added.$1,
                looseMl: product.looseMl + added.$2,
              );
              return SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.s4,
                  children: [
                    SectionHeader(title: l10n.afterRestock),
                    Text(product.stockLine(l10n, after), style: TS.semi14),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _syncCost(BuildContext context, RestockState state) {
    final text = DigitsInputFormatter.grouped(
      state.input[RestockField.cost] ?? '',
    );
    final controller = _controllers[RestockField.cost]!;
    if (controller.text == text) return;
    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  String? _error(
    RestockState state,
    RestockField field,
    AppLocalizations l10n,
  ) => state.errors[field]?.localized(l10n);
}
