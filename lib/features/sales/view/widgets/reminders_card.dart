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

const _shown = 3;

class RemindersCard extends StatelessWidget {
  final bool settled;

  const RemindersCard({super.key, this.settled = false});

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
        final rows = settled
            ? (sendable.isEmpty ? state.notified : const [])
            : sendable;
        if (rows.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsetsDirectional.only(
            top: settled ? 0 : AppSpacing.s12,
          ),
          child: DividedList(
            header: SectionHeader(
              title: l10n.remindersTitle,
              badge: CustomBadge(
                text: '${rows.length}',
                tone: settled ? AppTone.neutral : AppTone.warning,
              ),
              trailing: CustomElevatedButton(
                variant: ButtonVariant.text,
                size: ButtonSize.compact,
                onPressed: () => context.push(AppRoutes.oilRemindersPath),
                child: Text(l10n.viewAll),
              ),
            ),
            children: [
              for (final reminder in rows.take(_shown))
                reminderTile(context, state, reminder),
            ],
          ),
        );
      },
    );
  }
}
