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
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/divided_list.dart';
import '../../../core/widgets/metric_tile.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../backup/view_model/backup_cubit.dart';
import '../../backup/view_model/backup_state.dart';
import '../../settings/view_model/settings_cubit.dart';
import '../../settings/view_model/settings_state.dart';
import '../view_model/home_cubit.dart';
import '../view_model/home_state.dart';
import 'widgets/home_header.dart';
import 'widgets/low_stock_card.dart';
import 'widgets/top_debtors_card.dart';

class HomeView extends StatefulWidget {
  final Widget? remindersCard;
  final Widget? settledRemindersCard;

  const HomeView({super.key, this.remindersCard, this.settledRemindersCard});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => context.read<HomeCubit>().refreshDay(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<HomeCubit>();
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BlocSelector<SettingsCubit, SettingsState, String?>(
            selector: (state) => state.settings?.shopName,
            builder: (context, shopName) =>
                BlocBuilder<BackupCubit, BackupState>(
                  buildWhen: (previous, current) =>
                      previous.linked != current.linked ||
                      previous.health != current.health ||
                      previous.pending != current.pending ||
                      previous.isUploading != current.isUploading ||
                      previous.lastBackupAt != current.lastBackupAt,
                  builder: (context, backup) =>
                      BlocSelector<HomeCubit, HomeState, DateTime>(
                        selector: (state) => state.today,
                        builder: (context, today) => HomeHeader(
                          shopName: shopName ?? l10n.appTitle,
                          today: today,
                          backup: backup,
                          onBackupTap: () => context.go(AppRoutes.settingsPath),
                        ),
                      ),
                ),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: BlocBuilder<HomeCubit, HomeState>(
                buildWhen: (previous, current) =>
                    previous is! HomeLoaded ||
                    current is! HomeLoaded ||
                    previous.debt != current.debt ||
                    previous.debtors != current.debtors ||
                    previous.customers != current.customers ||
                    previous.profit != current.profit ||
                    previous.lowStock != current.lowStock ||
                    previous.topDebtors != current.topDebtors ||
                    previous.todaySalesCount != current.todaySalesCount ||
                    previous.todayCash != current.todayCash ||
                    previous.todayDebt != current.todayDebt ||
                    previous.monthNet != current.monthNet ||
                    previous.lastMonthNet != current.lastMonthNet,
                builder: (context, state) => switch (state) {
                  HomeLoading() => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  HomeError(:final failure) => ScrollableCenter(
                    child: CustomErrorView(
                      message: failure.localized(l10n),
                      onRetry: cubit.watch,
                    ),
                  ),
                  HomeLoaded() => _HomeBody(
                    state: state,
                    remindersCard: widget.remindersCard,
                    settledRemindersCard: widget.settledRemindersCard,
                  ),
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  final HomeLoaded state;
  final Widget? remindersCard;
  final Widget? settledRemindersCard;

  const _HomeBody({
    required this.state,
    required this.remindersCard,
    required this.settledRemindersCard,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final caption = TS.regular12.copyWith(color: scheme.onSurfaceVariant);
    final loss = state.profit.isNegative;
    final monthLoss = state.monthNet.isNegative;
    final delta = state.monthNet - state.lastMonthNet;
    final lastMonth = state.lastMonthNet.isNegative
        ? '${l10n.profitsLoss} ${AppFormat.money(-state.lastMonthNet)}'
        : AppFormat.money(state.lastMonthNet);
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.s16,
        AppSpacing.s12,
        AppSpacing.s16,
        AppSpacing.s16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s12,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s10,
              children: [
                Expanded(
                  child: CustomElevatedButton(
                    size: ButtonSize.xl,
                    onPressed: () => context.push(AppRoutes.newSalePath),
                    child: Text(l10n.newSale),
                  ),
                ),
                Expanded(
                  child: CustomElevatedButton(
                    size: ButtonSize.xl,
                    variant: ButtonVariant.tonal,
                    onPressed: () => context.go(AppRoutes.debtsPath),
                    child: Text(l10n.recordPayment),
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.s10,
                  children: [
                    Expanded(
                      child: MetricTile(
                        large: true,
                        icon: AppIcons.debts,
                        label: l10n.homeDebts,
                        money: state.debt,
                        caption: l10n.homeDebtors(state.debtors),
                        tone: state.debtors == 0 ? null : AppTone.danger,
                      ),
                    ),
                    Expanded(
                      child: MetricTile(
                        large: true,
                        icon: AppIcons.customers,
                        label: l10n.homeCustomers,
                        value: '${state.customers}',
                        caption: l10n.homeThisMonth,
                      ),
                    ),
                  ],
                ),
              ),
              ?remindersCard,
            ],
          ),
          if (state.topDebtors.isNotEmpty)
            TopDebtorsCard(
              debtors: state.topDebtors,
              onOpen: (debtor) => context.push(
                AppRoutes.customerStatementPath,
                extra: debtor.customer.id,
              ),
            ),
          DividedList(
            children: [
              AppListTile(
                title: l10n.homeTodaySoFar,
                subtitle: l10n.invoiceCount(state.todaySalesCount),
                meta: Text(
                  l10n.homeCashDebt(
                    AppFormat.money(state.todayCash),
                    AppFormat.money(state.todayDebt),
                  ),
                  style: caption,
                ),
                trailing: MoneyText(
                  state.todayCash + state.todayDebt,
                  size: MoneySize.sm,
                ),
              ),
              AppListTile(
                title: loss ? l10n.homeLoss : l10n.homeProfit,
                trailing: MoneyText(
                  loss ? -state.profit : state.profit,
                  size: MoneySize.sm,
                  tone: loss ? AppTone.danger : null,
                ),
                onTap: () => context.push(AppRoutes.profitsPath),
              ),
              AppListTile(
                title: l10n.homeMonthVsLast,
                subtitle: delta.isZero
                    ? l10n.homeMonthSame
                    : delta.isNegative
                    ? l10n.homeMonthDown(AppFormat.money(-delta))
                    : l10n.homeMonthUp(AppFormat.money(delta)),
                meta: Text(l10n.homeLastMonth(lastMonth), style: caption),
                trailing: MoneyText(
                  monthLoss ? -state.monthNet : state.monthNet,
                  size: MoneySize.sm,
                  tone: monthLoss ? AppTone.danger : null,
                ),
              ),
            ],
          ),
          if (state.lowStock.isNotEmpty)
            LowStockCard(
              products: state.lowStock,
              onViewAll: () => context.go(AppRoutes.productsPath),
              onTapProduct: (product) =>
                  context.push(AppRoutes.restockPath, extra: product.id),
            ),
          ?settledRemindersCard,
        ],
      ),
    );
  }
}
