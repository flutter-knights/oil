import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/custom_badge.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_empty_view.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/divided_list.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../../../core/widgets/section_header.dart';
import '../view_model/reminders_cubit.dart';
import '../view_model/reminders_state.dart';
import 'widgets/reminder_actions.dart';

class RemindersView extends StatelessWidget {
  const RemindersView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<RemindersCubit>();
    return BlocBuilder<RemindersCubit, RemindersState>(
      buildWhen: (previous, current) =>
          previous.all != current.all ||
          previous.today != current.today ||
          previous.failure != current.failure ||
          previous.sending != current.sending,
      builder: (context, state) {
        final sendable = state.sendable;
        final noPhone = state.noPhone;
        final notified = state.notified;
        final newReminder = CustomElevatedButton(
          size: ButtonSize.compact,
          icon: AppIcons.add,
          onPressed: () => context.push(AppRoutes.newReminderPath),
          child: Text(l10n.newReminder),
        );
        return AppScaffold(
          title: l10n.remindersTitle,
          actions: [newReminder],
          body: switch (state) {
            RemindersState(:final failure?) => ScrollableCenter(
              child: CustomErrorView(
                message: failure.localized(l10n),
                onRetry: cubit.watch,
              ),
            ),
            RemindersState(all: null) => const Center(
              child: CircularProgressIndicator(),
            ),
            _ when state.due.isEmpty && notified.isEmpty => ScrollableCenter(
              child: CustomEmptyView(
                icon: AppIcons.droplet,
                title: l10n.remindersEmpty,
                message: l10n.remindersEmptyHint,
                action: newReminder,
              ),
            ),
            _ => SingleChildScrollView(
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
                  if (sendable.isNotEmpty)
                    DividedList(
                      children: [
                        for (final reminder in sendable)
                          reminderTile(context, state, reminder),
                      ],
                    ),
                  if (noPhone.isNotEmpty)
                    DividedList(
                      header: SectionHeader(
                        title: l10n.remindersNoPhone,
                        badge: CustomBadge(
                          text: '${noPhone.length}',
                          tone: AppTone.neutral,
                        ),
                      ),
                      children: [
                        for (final reminder in noPhone)
                          reminderTile(context, state, reminder),
                      ],
                    ),
                  if (notified.isNotEmpty)
                    DividedList(
                      header: SectionHeader(
                        title: l10n.reminderNotified,
                        badge: CustomBadge(
                          text: '${notified.length}',
                          tone: AppTone.neutral,
                        ),
                      ),
                      children: [
                        for (final reminder in notified)
                          reminderTile(context, state, reminder),
                      ],
                    ),
                ],
              ),
            ),
          },
        );
      },
    );
  }
}
