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
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../view_model/void_sale_cubit.dart';
import '../../view_model/void_sale_state.dart';

Future<bool?> showVoidSaleSheet(BuildContext context, {required int saleId}) {
  return showAppBottomSheet<bool>(
    context: context,
    builder: (_) => BlocProvider(
      create: (_) => sl<VoidSaleCubit>()..load(saleId),
      child: _VoidSaleSheet(saleId: saleId),
    ),
  );
}

class _VoidSaleSheet extends StatelessWidget {
  final int saleId;

  const _VoidSaleSheet({required this.saleId});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<VoidSaleCubit>();
    return BlocConsumer<VoidSaleCubit, VoidSaleState>(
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
          case VoidSaleStatus.loading ||
              VoidSaleStatus.ready ||
              VoidSaleStatus.inProgress:
            break;
        }
      },
      builder: (context, state) {
        final preview = state.preview;
        final subtitle = preview == null
            ? l10n.invoiceTitle(saleId)
            : '${l10n.invoiceTitle(preview.invoice.id)} · ${preview.invoice.customerName}';
        return AppBottomSheet(
          title: l10n.voidSaleTitle,
          subtitle: subtitle,
          icon: AppIcons.delete,
          tone: AppTone.danger,
          footer: preview == null
              ? null
              : FormFooter(
                  decorated: false,
                  primaryTone: AppTone.danger,
                  onPrimary: cubit.confirm,
                  primaryLabel: l10n.voidSaleConfirm,
                  isLoading: state.isBusy,
                  onSecondary: state.isBusy
                      ? null
                      : () => Navigator.of(context).pop(false),
                  secondaryLabel: l10n.voidSaleKeep,
                ),
          child: switch (state.status) {
            VoidSaleStatus.loading => const Padding(
              padding: EdgeInsetsDirectional.all(AppSpacing.s20),
              child: Center(child: CircularProgressIndicator()),
            ),
            _ when preview == null => Text(
              state.failure?.localized(l10n) ?? l10n.genericError,
              style: TS.regular13.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
            _ => Text(
              preview.hasCollections
                  ? l10n.voidSaleWithCollections
                  : l10n.voidSaleBody,
              style: TS.regular13.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          },
        );
      },
    );
  }
}
