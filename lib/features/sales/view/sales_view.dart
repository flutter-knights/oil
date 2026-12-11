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
import '../../../core/widgets/app_list_tile.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_search_bar.dart';
import '../../../core/widgets/custom_badge.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_empty_view.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/divided_list.dart';
import '../../../core/widgets/metric_tile.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/section_header.dart';
import '../model/expense.dart';
import '../model/sale_summary.dart';
import '../view_model/reminders_cubit.dart';
import '../view_model/reminders_state.dart';
import '../view_model/sales_cubit.dart';
import '../view_model/sales_state.dart';
import 'widgets/day_navigator.dart';
import 'widgets/expense_sheet.dart';
import 'widgets/expense_tile.dart';
import 'widgets/sale_tile.dart';
import 'widgets/void_sale_sheet.dart';

class SalesView extends StatefulWidget {
  const SalesView({super.key});

  @override
  State<SalesView> createState() => _SalesViewState();
}

class _SalesViewState extends State<SalesView> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => context.read<SalesCubit>().refreshDay(),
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
    final cubit = context.read<SalesCubit>();
    return AppScaffold(
      title: l10n.navSales,
      actions: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.s8,
          children: [
            CustomElevatedButton(
              variant: ButtonVariant.ghost,
              size: ButtonSize.compact,
              icon: AppIcons.add,
              onPressed: () {
                cubit.refreshDay();
                _openExpense(context);
              },
              child: Text(l10n.expenseAction),
            ),
            CustomElevatedButton(
              size: ButtonSize.compact,
              icon: AppIcons.add,
              onPressed: () {
                cubit.refreshDay();
                final SalesState(:day, :today) = cubit.state;
                context.push(
                  AppRoutes.newSalePath,
                  extra: day == today ? null : day,
                );
              },
              child: Text(l10n.newSale),
            ),
          ],
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.s16,
              AppSpacing.s12,
              AppSpacing.s16,
              AppSpacing.s4,
            ),
            child: AppSearchBar(
              hintText: l10n.salesSearchHint,
              onChanged: cubit.search,
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.s16,
              vertical: AppSpacing.s4,
            ),
            child: BlocBuilder<SalesCubit, SalesState>(
              buildWhen: (previous, current) =>
                  previous.day != current.day ||
                  previous.today != current.today,
              builder: (context, state) => DayNavigator(
                day: state.day,
                today: state.today,
                onPrevious: cubit.previousDay,
                onNext: cubit.nextDay,
              ),
            ),
          ),
          const _RemindersRow(),
          Expanded(
            child: BlocBuilder<SalesCubit, SalesState>(
              buildWhen: (previous, current) =>
                  previous is! SalesLoaded ||
                  current is! SalesLoaded ||
                  previous.sales != current.sales ||
                  previous.matches != current.matches ||
                  previous.expenses != current.expenses,
              builder: (context, state) => switch (state) {
                SalesLoading() => const Center(
                  child: CircularProgressIndicator(),
                ),
                SalesError(:final failure) => ScrollableCenter(
                  child: CustomErrorView(
                    message: failure.localized(l10n),
                    onRetry: cubit.watch,
                  ),
                ),
                SalesLoaded() => _SalesDay(state: state),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RemindersRow extends StatelessWidget {
  const _RemindersRow();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RemindersCubit, RemindersState>(
      buildWhen: (previous, current) =>
          previous.all != current.all || previous.today != current.today,
      builder: (context, state) {
        final due = state.due.length;
        if (due == 0) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.s16,
            vertical: AppSpacing.s4,
          ),
          child: SectionCard(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.s14,
            ),
            child: AppListTile(
              leading: Icon(
                AppIcons.droplet,
                size: 20,
                color: context.colorScheme.primary,
              ),
              title: context.l10n.remindersTitle,
              badge: CustomBadge(text: '$due', tone: AppTone.warning),
              onTap: () => context.push(AppRoutes.oilRemindersPath),
            ),
          ),
        );
      },
    );
  }
}

class _SalesDay extends StatelessWidget {
  final SalesLoaded state;

  const _SalesDay({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.s16,
        AppSpacing.s8,
        AppSpacing.s16,
        AppSpacing.s16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s12,
        children: [
          Row(
            spacing: AppSpacing.s8,
            children: [
              Expanded(
                child: MetricTile(
                  label: l10n.dayTotal,
                  money: state.total,
                  inlineMoney: true,
                ),
              ),
              Expanded(
                child: MetricTile(
                  label: l10n.expensesMetric,
                  money: state.expensesTotal,
                  tone: AppTone.danger,
                  inlineMoney: true,
                ),
              ),
              Expanded(
                child: MetricTile(
                  label: l10n.deferredMetric,
                  value: l10n.invoiceCount(state.debtCount),
                  tone: AppTone.warning,
                ),
              ),
            ],
          ),
          if (state.sales.isEmpty)
            CustomEmptyView(title: l10n.noSalesOnDay, icon: AppIcons.sales)
          else if (state.matches.isEmpty)
            CustomEmptyView(title: l10n.noResults, icon: AppIcons.search)
          else
            _section(
              SectionHeader(title: l10n.invoicesHeader(state.matches.length)),
              [
                for (final sale in state.matches)
                  SaleTile(
                    sale: sale,
                    onTap: () =>
                        context.push(AppRoutes.invoicePath, extra: sale.id),
                    onLongPress: sale.isVoided
                        ? null
                        : () => _openVoidSale(context, sale),
                  ),
              ],
            ),
          if (state.expenses.isNotEmpty)
            _section(
              SectionHeader(
                title: l10n.dayExpensesHeader(state.expenses.length),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.s6,
                  children: [
                    Text(
                      l10n.total,
                      style: TS.regular12.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    MoneyText(
                      state.expensesTotal,
                      tone: AppTone.danger,
                      inlineStyle: TS.bold14,
                    ),
                  ],
                ),
              ),
              [
                for (final expense in state.expenses)
                  ExpenseTile(
                    expense: expense,
                    onTap: () => _openExpense(context, expense),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _section(Widget header, List<Widget> rows) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.s8,
    children: [
      header,
      DividedList(children: rows),
    ],
  );
}

Future<void> _openVoidSale(BuildContext context, SaleSummary sale) async {
  final voided = await showVoidSaleSheet(
    context,
    saleId: sale.id,
    customerName: sale.customerName,
  );
  if (!context.mounted || voided != true) return;
  CustomSnackBar.showSuccess(context, message: context.l10n.saleVoided);
}

Future<void> _openExpense(BuildContext context, [Expense? expense]) async {
  final outcome = await showExpenseSheet(
    context,
    day: context.read<SalesCubit>().state.day,
    expense: expense,
  );
  if (!context.mounted) return;
  final l10n = context.l10n;
  switch (outcome) {
    case ExpenseOutcome.saved:
      CustomSnackBar.showSuccess(context, message: l10n.expenseSaved);
    case ExpenseOutcome.deleted:
      CustomSnackBar.showSuccess(context, message: l10n.expenseDeleted);
    case null:
      break;
  }
}
