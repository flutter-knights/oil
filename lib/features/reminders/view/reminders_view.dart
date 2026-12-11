import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../app/theme/typography_styles.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/custom_badge.dart';
import '../../../core/widgets/custom_empty_view.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/divided_list.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_header.dart';
import '../model/reminders.dart';
import '../view_model/reminders_cubit.dart';
import '../view_model/reminders_state.dart';
import 'widgets/reminder_actions.dart';
import 'widgets/reminder_tile.dart';

class RemindersView extends StatelessWidget {
  const RemindersView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<RemindersCubit>();
    return BlocBuilder<RemindersCubit, RemindersState>(
      builder: (context, state) {
        final count = state.failure == null
            ? (state.reminders?.due.length ?? 0) +
                  (state.reminders?.noPhone.length ?? 0)
            : 0;
        return AppScaffold(
          title: l10n.remindersTitle,
          subtitle: count > 0 ? l10n.remindersSummary(count) : null,
          body: switch (state) {
            RemindersState(:final failure?) => ScrollableCenter(
              child: CustomErrorView(
                message: failure.localized(l10n),
                onRetry: cubit.start,
              ),
            ),
            RemindersState(reminders: null) => const Center(
              child: CircularProgressIndicator(),
            ),
            RemindersState(:final reminders?) when reminders.isEmpty =>
              ScrollableCenter(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.s16,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomEmptyView(
                      icon: AppIcons.droplet,
                      title: l10n.remindersEmpty,
                      message: l10n.remindersEmptyHint,
                    ),
                    _Footer(startedOn: state.startedOn),
                  ],
                ),
              ),
            RemindersState(:final reminders?) => _RemindersBody(
              state: state,
              reminders: reminders,
            ),
          },
        );
      },
    );
  }
}

class _RemindersBody extends StatelessWidget {
  final RemindersState state;
  final Reminders reminders;

  const _RemindersBody({required this.state, required this.reminders});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget tile(Reminder reminder, {bool recent = false}) => ReminderTile(
      reminder: reminder,
      today: state.today,
      recent: recent,
      onMenu: () => openReminderExits(context, reminder),
      onSend: () => sendReminder(context, reminder),
    );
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
          if (reminders.due.isNotEmpty)
            DividedList(children: [for (final r in reminders.due) tile(r)]),
          if (reminders.noPhone.isNotEmpty)
            _Section(
              title: l10n.remindersNoPhone,
              hint: l10n.remindersNoPhoneHint,
              children: [for (final r in reminders.noPhone) tile(r)],
            ),
          if (reminders.recent.isNotEmpty)
            _Section(
              title: l10n.remindersRecent,
              hint: l10n.remindersRecentHint,
              children: [
                for (final r in reminders.recent) tile(r, recent: true),
              ],
            ),
          _Footer(startedOn: state.startedOn),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String hint;
  final List<Widget> children;

  const _Section({
    required this.title,
    required this.hint,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s8,
      children: [
        SectionHeader(
          title: title,
          badge: CustomBadge(text: '${children.length}', tone: AppTone.neutral),
        ),
        Text(
          hint,
          style: TS.regular12.copyWith(
            color: context.colorScheme.onSurfaceVariant,
          ),
        ),
        DividedList(children: children),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  final DateTime? startedOn;

  const _Footer({required this.startedOn});

  @override
  Widget build(BuildContext context) {
    final from = startedOn;
    if (from == null) return const SizedBox.shrink();
    return Text(
      context.l10n.remindersFrom(AppFormat.dayMonth(from, context.locale)),
      textAlign: TextAlign.center,
      style: TS.regular12.copyWith(color: context.colorScheme.onSurfaceVariant),
    );
  }
}
