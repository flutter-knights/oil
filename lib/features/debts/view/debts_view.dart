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
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_search_bar.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_empty_view.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_icon_button.dart';
import '../../../core/widgets/divided_list.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_card.dart';
import '../view_model/debts_cubit.dart';
import '../view_model/debts_state.dart';
import 'widgets/debtor_tile.dart';

class DebtsView extends StatelessWidget {
  const DebtsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppScaffold(
      title: l10n.navDebts,
      actions: [
        CustomIconButton(
          icon: AppIcons.store,
          tooltip: l10n.suppliersTooltip,
          style: CustomIconButtonStyle.soft,
          onTap: () => context.push(AppRoutes.suppliersPath),
        ),
        CustomElevatedButton(
          size: ButtonSize.compact,
          icon: AppIcons.add,
          onPressed: () => context.push(AppRoutes.openingDebtPath),
          child: Text(l10n.openingDebt),
        ),
      ],
      body: BlocBuilder<DebtsCubit, DebtsState>(
        builder: (context, state) => switch (state) {
          DebtsLoading() => const Center(child: CircularProgressIndicator()),
          DebtsError(:final failure) => ScrollableCenter(
            child: CustomErrorView(
              message: failure.localized(l10n),
              onRetry: context.read<DebtsCubit>().watch,
            ),
          ),
          DebtsLoaded(debtors: []) => ScrollableCenter(
            child: CustomEmptyView(
              title: l10n.debtsEmpty,
              icon: AppIcons.debts,
            ),
          ),
          DebtsLoaded() => _Debtors(state: state),
        },
      ),
    );
  }
}

class _Debtors extends StatelessWidget {
  final DebtsLoaded state;

  const _Debtors({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final label = TS.regular12.copyWith(color: scheme.onSurfaceVariant);
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s12,
        children: [
          SectionCard(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.debtsTotal, style: label),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: MoneyText(
                        state.total,
                        size: MoneySize.xl,
                        tone: AppTone.danger,
                      ),
                    ),
                  ],
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(l10n.debtsCustomers, style: label),
                    Text(
                      '${state.count}',
                      style: TS.bold28.copyWith(color: scheme.onSurface),
                    ),
                  ],
                ),
              ],
            ),
          ),
          AppSearchBar(
            hintText: l10n.debtsSearchHint,
            onChanged: context.read<DebtsCubit>().search,
          ),
          if (state.matches.isEmpty)
            CustomEmptyView(title: l10n.noResults, icon: AppIcons.search)
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s8,
              children: [
                Text(l10n.debtsOrder, style: label),
                DividedList(
                  children: [
                    for (final debtor in state.matches)
                      DebtorTile(
                        statement: debtor,
                        onTap: () => context.push(
                          AppRoutes.customerStatementPath,
                          extra: debtor.customer.id,
                        ),
                      ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }
}
