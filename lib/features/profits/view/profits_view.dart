import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../app/theme/typography_styles.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/presentation/utils/relative_day.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_list_tile.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_segmented_control.dart';
import '../../../core/widgets/divided_list.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/period_navigator.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_card.dart';
import '../../../core/widgets/section_header.dart';
import '../model/profit_period.dart';
import '../view_model/profits_cubit.dart';
import '../view_model/profits_state.dart';
import 'widgets/profit_text.dart';

class ProfitsView extends StatefulWidget {
  const ProfitsView({super.key});

  @override
  State<ProfitsView> createState() => _ProfitsViewState();
}

class _ProfitsViewState extends State<ProfitsView> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => context.read<ProfitsCubit>().refreshDay(),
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
    final cubit = context.read<ProfitsCubit>();
    return AppScaffold(
      title: l10n.exportProfits,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.s16,
              AppSpacing.s12,
              AppSpacing.s16,
              AppSpacing.s4,
            ),
            child: BlocSelector<ProfitsCubit, ProfitsState, ProfitPeriod>(
              selector: (state) => state.period,
              builder: (context, period) => CustomSegmentedControl(
                selected: period,
                segments: [
                  for (final kind in ProfitPeriod.values)
                    (kind, kind.label(l10n)),
                ],
                onSegmentChanged: cubit.select,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.s16,
              vertical: AppSpacing.s4,
            ),
            child: BlocBuilder<ProfitsCubit, ProfitsState>(
              buildWhen: (previous, current) =>
                  previous.period != current.period ||
                  previous.start != current.start ||
                  previous.today != current.today,
              builder: (context, state) => PeriodNavigator(
                title: state.period.title(
                  l10n,
                  context.locale,
                  state.start,
                  today: state.today,
                ),
                subtitle: state.period.subtitle(
                  l10n,
                  context.locale,
                  state.start,
                ),
                previousTooltip: state.period.previousTooltip(l10n),
                nextTooltip: state.period.nextTooltip(l10n),
                onPrevious: cubit.previous,
                onNext: state.isCurrent ? null : cubit.next,
              ),
            ),
          ),
          Expanded(
            child: BlocBuilder<ProfitsCubit, ProfitsState>(
              buildWhen: (previous, current) =>
                  previous is! ProfitsLoaded ||
                  current is! ProfitsLoaded ||
                  previous.period != current.period ||
                  previous.profit != current.profit ||
                  previous.today != current.today,
              builder: (context, state) => switch (state) {
                ProfitsLoading() => const Center(
                  child: CircularProgressIndicator(),
                ),
                ProfitsError(:final failure) => ScrollableCenter(
                  child: CustomErrorView(
                    message: failure.localized(l10n),
                    onRetry: cubit.watch,
                  ),
                ),
                ProfitsLoaded() => _ProfitsBody(state: state),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfitsBody extends StatelessWidget {
  final ProfitsLoaded state;

  const _ProfitsBody({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final profit = state.profit;
    final net = profit.net;
    final loss = net.isNegative;
    final days = profit.days;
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
          SectionCard(
            child: MergeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loss ? l10n.profitsLoss : l10n.exportNet,
                    style: TS.regular12.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: MoneyText(
                      loss ? -net : net,
                      size: MoneySize.xl,
                      tone: loss ? AppTone.danger : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
          DividedList(
            children: [
              _Figure(title: l10n.navSales, amount: profit.salesTotal),
              _Figure(title: l10n.cost, amount: profit.cost),
              _Figure(
                title: l10n.exportSalesProfit,
                amount: profit.salesProfit,
                tone: profit.salesProfit.isNegative ? AppTone.danger : null,
              ),
              _Figure(
                title: l10n.exportExpenses,
                amount: profit.expenseTotal,
                tone: AppTone.danger,
              ),
            ],
          ),
          if (state.period != ProfitPeriod.day && days.isNotEmpty)
            DividedList(
              header: SectionHeader(title: l10n.exportDaily),
              children: [
                for (final day in days)
                  MergeSemantics(
                    child: AppListTile(
                      title: relativeDay(
                        l10n,
                        context.locale,
                        day.day,
                        today: state.today,
                      ),
                      subtitle: l10n.profitsDayLine(
                        AppFormat.money(day.salesProfit),
                        AppFormat.money(day.expenses),
                      ),
                      trailing: MoneyText(
                        day.net,
                        inlineStyle: TS.bold14,
                        tone: day.net.isNegative ? AppTone.danger : null,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  final String title;
  final Money amount;
  final AppTone? tone;

  const _Figure({required this.title, required this.amount, this.tone});

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: AppListTile(
        title: title,
        trailing: MoneyText(amount, inlineStyle: TS.bold14, tone: tone),
      ),
    );
  }
}
