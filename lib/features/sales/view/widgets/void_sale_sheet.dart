import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/di/dependency_injection.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../model/void_preview.dart';
import '../../view_model/void_sale_cubit.dart';
import '../../view_model/void_sale_state.dart';

Future<bool?> showVoidSaleSheet(
  BuildContext context, {
  required int saleId,
  required String customerName,
}) {
  return showAppBottomSheet<bool>(
    context: context,
    enableDrag: false,
    builder: (_) => BlocProvider(
      create: (_) => sl<VoidSaleCubit>()..load(saleId),
      child: _VoidSaleSheet(saleId: saleId, customerName: customerName),
    ),
  );
}

class _VoidSaleSheet extends StatelessWidget {
  final int saleId;
  final String customerName;

  const _VoidSaleSheet({required this.saleId, required this.customerName});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<VoidSaleCubit>();
    return BlocListener<VoidSaleCubit, VoidSaleState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case VoidSaleStatus.voided:
            Navigator.of(context).pop(true);
          case VoidSaleStatus.failed:
            CustomSnackBar.showError(
              context,
              message: state.failure?.localized(l10n) ?? l10n.genericError,
            );
            if (state.preview == null) Navigator.of(context).pop(false);
          case VoidSaleStatus.idle || VoidSaleStatus.inProgress:
            break;
        }
      },
      child: BlocBuilder<VoidSaleCubit, VoidSaleState>(
        builder: (context, state) {
          final preview = state.preview;
          return PopScope(
            canPop: !state.isBusy,
            child: AppBottomSheet(
              showHandle: false,
              title: l10n.voidSaleTitle,
              subtitle:
                  '${l10n.invoiceTitle(saleId)} · ${AppFormat.isolate(customerName)}',
              icon: AppIcons.delete,
              tone: AppTone.danger,
              footer: preview == null
                  ? null
                  : FormFooter(
                      decorated: false,
                      primaryTone: AppTone.danger,
                      onPrimary: () => cubit.confirm(saleId),
                      primaryLabel: l10n.voidSaleConfirm,
                      isLoading: state.isBusy,
                      onSecondary: state.isBusy
                          ? null
                          : () => Navigator.of(context).pop(false),
                      secondaryLabel: l10n.voidSaleKeep,
                    ),
              child: preview == null
                  ? const Padding(
                      padding: EdgeInsetsDirectional.all(AppSpacing.s20),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : _VoidSaleBody(preview: preview),
            ),
          );
        },
      ),
    );
  }
}

class _VoidSaleBody extends StatelessWidget {
  final VoidPreview preview;

  const _VoidSaleBody({required this.preview});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = TS.regular13.copyWith(
      color: context.colorScheme.onSurfaceVariant,
    );
    final reopens = preview.reopens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s8,
      children: [
        if (!preview.isOpening)
          Text(
            preview.takesStock ? l10n.voidSaleStock : l10n.voidSaleNoStock,
            style: style,
          ),
        if (preview.hasDownPayment)
          Text(l10n.voidSaleDownPayment, style: style),
        if (preview.hasCollections)
          Text(l10n.voidSaleCollections, style: style),
        if (reopens.isNotEmpty)
          Text(
            l10n.voidSaleReopens(reopens.map(l10n.invoiceTitle).join(' · ')),
            style: TS.medium12.copyWith(color: AppTone.warning.colors.color),
          ),
        Text(
          preview.isOpening ? l10n.voidOpeningDebt : l10n.voidSaleMarked,
          style: style,
        ),
      ],
    );
  }
}
