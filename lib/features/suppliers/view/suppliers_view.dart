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
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/widgets/app_list_tile.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/custom_badge.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_empty_view.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/divided_list.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_card.dart';
import '../model/supplier_account.dart';
import '../view_model/suppliers_cubit.dart';
import '../view_model/suppliers_state.dart';
import 'widgets/new_supplier_sheet.dart';

class SuppliersView extends StatelessWidget {
  const SuppliersView({super.key});

  void _add(BuildContext context, SuppliersLoaded state) =>
      showNewSupplierSheet(context, names: state.names);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final loaded = context.select<SuppliersCubit, SuppliersLoaded?>(
      (cubit) => switch (cubit.state) {
        final SuppliersLoaded state => state,
        _ => null,
      },
    );
    return AppScaffold(
      title: l10n.suppliersTitle,
      actions: [
        CustomElevatedButton(
          size: ButtonSize.compact,
          icon: AppIcons.add,
          onPressed: loaded == null ? null : () => _add(context, loaded),
          child: Text(l10n.newSupplier),
        ),
      ],
      body: BlocBuilder<SuppliersCubit, SuppliersState>(
        builder: (context, state) => switch (state) {
          SuppliersLoading() => const Center(
            child: CircularProgressIndicator(),
          ),
          SuppliersError(:final failure) => ScrollableCenter(
            child: CustomErrorView(
              message: failure.localized(l10n),
              onRetry: context.read<SuppliersCubit>().watch,
            ),
          ),
          SuppliersLoaded(accounts: []) && final SuppliersLoaded empty =>
            ScrollableCenter(
              child: CustomEmptyView(
                title: l10n.suppliersEmpty,
                message: l10n.suppliersEmptyMessage,
                icon: AppIcons.store,
                action: CustomElevatedButton(
                  icon: AppIcons.add,
                  onPressed: () => _add(context, empty),
                  child: Text(l10n.suppliersEmptyAction),
                ),
              ),
            ),
          SuppliersLoaded() => _Suppliers(state: state),
        },
      ),
    );
  }
}

class _Suppliers extends StatelessWidget {
  final SuppliersLoaded state;

  const _Suppliers({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = TS.regular12.copyWith(
      color: context.colorScheme.onSurfaceVariant,
    );
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s12,
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.suppliersOwedCaption, style: label),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: MoneyText(
                    state.total,
                    size: MoneySize.lg,
                    tone: AppTone.danger,
                  ),
                ),
                Text(
                  l10n.suppliersOwing(state.owing, state.accounts.length),
                  style: label,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s8,
            children: [
              Text(l10n.suppliersSorted, style: label),
              DividedList(
                children: [
                  for (final account in state.accounts)
                    _SupplierTile(account: account),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SupplierTile extends StatelessWidget {
  final SupplierAccount account;

  const _SupplierTile({required this.account});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final owed = account.remaining.piasters > 0;
    return AppListTile(
      title: account.supplier.name,
      subtitle: owed
          ? l10n.supplierOwes(AppFormat.money(account.remaining))
          : null,
      badge: owed
          ? null
          : CustomBadge(text: l10n.supplierSettled, tone: AppTone.success),
      onTap: () =>
          context.push(AppRoutes.supplierPath, extra: account.supplier.id),
    );
  }
}
