import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/widgets/app_list_tile.dart';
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

class HomeView extends StatefulWidget {
  const HomeView({super.key});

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
                BlocSelector<BackupCubit, BackupState, DateTime?>(
                  selector: (state) => state.lastBackupAt,
                  builder: (context, lastBackupAt) =>
                      BlocSelector<HomeCubit, HomeState, DateTime>(
                        selector: (state) => state.today,
                        builder: (context, today) => HomeHeader(
                          shopName: shopName ?? l10n.appTitle,
                          today: today,
                          lastBackupAt: lastBackupAt,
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
                    previous.lowStock != current.lowStock,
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
                  HomeLoaded() => _HomeBody(state: state),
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

  const _HomeBody({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final loss = state.profit.isNegative;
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
          DividedList(
            children: [
              AppListTile(
                title: loss ? l10n.homeLoss : l10n.homeProfit,
                trailing: MoneyText(
                  loss ? -state.profit : state.profit,
                  size: MoneySize.sm,
                  tone: loss ? AppTone.danger : null,
                ),
                onTap: () => context.push(AppRoutes.profitsPath),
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
        ],
      ),
    );
  }
}
