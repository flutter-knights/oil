import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/custom_elevated_button.dart';
import '../../../../core/widgets/divided_list.dart';
import '../../../../core/widgets/section_header.dart';
import '../../view_model/reminders_cubit.dart';
import '../../view_model/reminders_state.dart';
import 'reminder_actions.dart';
import 'reminder_tile.dart';

const _shown = 3;

class RemindersCard extends StatelessWidget {
  const RemindersCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<RemindersCubit, RemindersState>(
      buildWhen: (previous, current) =>
          previous.all != current.all ||
          previous.today != current.today ||
          previous.sending != current.sending,
      builder: (context, state) {
        final sendable = state.sendable;
        if (sendable.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsetsDirectional.only(top: AppSpacing.s12),
          child: DividedList(
            header: SectionHeader(
              title: l10n.remindersTitle,
              badge: CustomBadge(
                text: '${sendable.length}',
                tone: AppTone.warning,
              ),
              trailing: CustomElevatedButton(
                variant: ButtonVariant.text,
                size: ButtonSize.compact,
                onPressed: () => context.push(AppRoutes.oilRemindersPath),
                child: Text(l10n.viewAll),
              ),
            ),
            children: [
              for (final reminder in sendable.take(_shown))
                ReminderTile(
                  reminder: reminder,
                  today: state.today,
                  onMenu: () => openReminderMenu(context, reminder),
                  onAction: state.sending.contains(reminder.saleId)
                      ? null
                      : () => sendReminder(context, reminder),
                ),
            ],
          ),
        );
      },
    );
  }
}
