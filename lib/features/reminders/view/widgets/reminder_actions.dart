import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/locale_info.dart';
import '../../../../core/presentation/utils/whatsapp_sending.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../settings/view_model/settings_cubit.dart';
import '../../model/reminders.dart';
import '../../view_model/reminders_cubit.dart';
import 'reminder_exits_sheet.dart';
import 'reminder_text.dart';

const _undoWindow = Duration(seconds: 6);
const _undoAfterWhatsapp = Duration(seconds: 15);

final _sending = <String>{};

Future<void> sendReminder(BuildContext context, Reminder reminder) async {
  if (!_sending.add(reminder.key)) return;
  try {
    final cubit = context.read<RemindersCubit>();
    final l10n = context.l10n;
    final ar = lookupAppLocalizations(const Locale('ar'));
    final shop = context.read<SettingsCubit>().state.settings?.shopName;
    final opened = await sendTextOnWhatsapp(
      context,
      text: reminder.message(ar, shop ?? ar.appTitle),
      phone: reminder.phone,
    );
    if (!opened || !context.mounted) return;
    final previous = cubit.opened(reminder);
    CustomSnackBar.showSuccess(
      context,
      message: l10n.reminderOpened(AppFormat.isolate(reminder.name)),
      duration: _undoAfterWhatsapp,
      actionLabel: l10n.undo,
      onAction: () => cubit.restore(reminder.key, previous),
    );
  } finally {
    _sending.remove(reminder.key);
  }
}

Future<void> openReminderExits(BuildContext context, Reminder reminder) async {
  final cubit = context.read<RemindersCubit>();
  final l10n = context.l10n;
  final today = cubit.state.today;
  final exit = await showReminderExitsSheet(
    context,
    reminder,
    DateTime(today.year, today.month, today.day + snoozeDays),
  );
  if (exit == null || !context.mounted) return;
  final previous = switch (exit) {
    ReminderExit.elsewhere => cubit.changedElsewhere(reminder),
    ReminderExit.snooze => cubit.snoozed(reminder),
    ReminderExit.stop => cubit.stopped(reminder),
  };
  CustomSnackBar.showSuccess(
    context,
    message: switch (exit) {
      ReminderExit.elsewhere => l10n.reminderElsewhereDone(
        AppFormat.isolate(reminder.name),
      ),
      ReminderExit.snooze => l10n.reminderSnoozedDone(
        AppFormat.isolate(reminder.name),
      ),
      ReminderExit.stop => l10n.reminderStoppedDone(
        AppFormat.isolate(reminder.name),
      ),
    },
    duration: _undoWindow,
    actionLabel: l10n.undo,
    onAction: () => cubit.restore(reminder.key, previous),
  );
}
