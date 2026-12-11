import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/locale_info.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/presentation/utils/whatsapp_sending.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../settings/view_model/settings_cubit.dart';
import '../../model/reminder.dart';
import '../../view_model/reminders_cubit.dart';
import '../../view_model/reminders_state.dart';
import 'reminder_sheet.dart';
import 'reminder_text.dart';
import 'reminder_tile.dart';

const _sendUndo = Duration(seconds: 15);
const _removeUndo = Duration(seconds: 6);

enum _Choice { change, remove }

ReminderTile reminderTile(
  BuildContext context,
  RemindersState state,
  Reminder reminder,
) => ReminderTile(
  reminder: reminder,
  today: state.today,
  onMenu: () => openReminderMenu(context, reminder),
  onAction: state.sending.contains(reminder.saleId)
      ? null
      : reminder.canSend
      ? () => sendReminder(context, reminder)
      : () => showReminderSheet(context, reminder.target),
);

Future<void> sendReminder(BuildContext context, Reminder reminder) async {
  final cubit = context.read<RemindersCubit>();
  if (!cubit.beginSend(reminder.saleId)) return;
  try {
    final l10n = context.l10n;
    final ar = lookupAppLocalizations(const Locale('ar'));
    final shopName =
        context.read<SettingsCubit>().state.settings?.shopName ?? ar.appTitle;
    final opened = await sendTextOnWhatsapp(
      context,
      text: reminder.message(ar, shopName),
      phone: reminder.phone,
    );
    if (!opened) return;
    final failure = await cubit.markSent(reminder);
    if (!context.mounted) return;
    if (failure != null) return _showFailure(context, failure);
    CustomSnackBar.showSuccess(
      context,
      message: l10n.reminderOpened(AppFormat.isolate(reminder.name)),
      duration: _sendUndo,
      actionLabel: l10n.undo,
      onAction: () => _undo(context, cubit.unmarkSent(reminder)),
    );
  } finally {
    cubit.endSend(reminder.saleId);
  }
}

Future<void> openReminderMenu(BuildContext context, Reminder reminder) async {
  final cubit = context.read<RemindersCubit>();
  final l10n = context.l10n;
  final choice = await showAppBottomSheet<_Choice>(
    context: context,
    builder: (sheetContext) => AppBottomSheet(
      title: reminder.name,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppListTile(
            title: l10n.reminderChange,
            showChevron: false,
            onTap: () => Navigator.of(sheetContext).pop(_Choice.change),
          ),
          AppListTile(
            title: l10n.reminderRemove,
            showChevron: false,
            onTap: () => Navigator.of(sheetContext).pop(_Choice.remove),
          ),
        ],
      ),
    ),
  );
  if (choice == null || !context.mounted) return;
  switch (choice) {
    case _Choice.change:
      await showReminderSheet(context, reminder.target);
    case _Choice.remove:
      final failure = await cubit.remove(reminder);
      if (!context.mounted) return;
      if (failure != null) return _showFailure(context, failure);
      CustomSnackBar.showSuccess(
        context,
        message: l10n.reminderRemoved(AppFormat.isolate(reminder.name)),
        duration: _removeUndo,
        actionLabel: l10n.undo,
        onAction: () => _undo(context, cubit.restore(reminder)),
      );
  }
}

Future<void> _undo(BuildContext context, Future<Failure?> write) async {
  final failure = await write;
  if (failure != null && context.mounted) _showFailure(context, failure);
}

void _showFailure(BuildContext context, Failure failure) =>
    CustomSnackBar.showError(context, message: failure.localized(context.l10n));
