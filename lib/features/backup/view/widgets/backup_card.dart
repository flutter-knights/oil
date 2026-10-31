import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/widgets/custom_elevated_button.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/section_card.dart';
import '../../view_model/backup_cubit.dart';
import '../../view_model/backup_state.dart';
import 'backup_copies_sheet.dart';
import 'backup_text.dart';
import 'found_copies_sheet.dart';
import 'restore_confirm_sheet.dart';

const _backUpRuns = {
  BackupStatus.checking,
  BackupStatus.found,
  BackupStatus.backingUp,
};

const _restoreRuns = {
  BackupStatus.listing,
  BackupStatus.choosing,
  BackupStatus.restoring,
};

class BackupCard extends StatelessWidget {
  const BackupCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<BackupCubit, BackupState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        final l10n = context.l10n;
        switch (state.status) {
          case BackupStatus.backedUp:
            CustomSnackBar.showSuccess(context, message: l10n.backupDone);
          case BackupStatus.restored:
            CustomSnackBar.showSuccess(context, message: l10n.backupRestored);
          case BackupStatus.failed when state.failure is! CancelledFailure:
            CustomSnackBar.showError(
              context,
              message: state.failure?.localized(l10n) ?? l10n.genericError,
            );
          case BackupStatus.found:
            _answerFound(context, state);
          case BackupStatus.choosing:
            _chooseCopy(context, state);
          default:
            break;
        }
      },
      child: BlocBuilder<BackupCubit, BackupState>(
        buildWhen: (previous, current) =>
            previous.today != current.today ||
            previous.lastBackupAt != current.lastBackupAt ||
            previous.linked != current.linked ||
            previous.pending != current.pending ||
            previous.health != current.health ||
            previous.status != current.status,
        builder: (context, state) => _BackupBody(state: state),
      ),
    );
  }

  Future<void> _answerFound(BuildContext context, BackupState state) async {
    final cubit = context.read<BackupCubit>();
    final answer = await showFoundCopiesSheet(
      context,
      state.copies.first,
      today: state.today,
    );
    switch (answer) {
      case true:
        cubit.restoreInstead();
      case false:
        cubit.backUpOver();
      case null:
        cubit.cancelRestore();
    }
  }

  Future<void> _chooseCopy(BuildContext context, BackupState state) async {
    final cubit = context.read<BackupCubit>();
    if (state.copies.isEmpty) {
      CustomSnackBar.showError(context, message: context.l10n.backupNoCopies);
      cubit.cancelRestore();
      return;
    }
    final copy = await showBackupCopiesSheet(
      context,
      copies: state.copies,
      today: state.today,
    );
    if (copy == null || !context.mounted) {
      cubit.cancelRestore();
      return;
    }
    final confirmed = await showRestoreConfirmSheet(
      context,
      copy,
      today: state.today,
      pending: state.pending,
    );
    if (confirmed == true) {
      cubit.restore(copy);
    } else {
      cubit.cancelRestore();
    }
  }
}

class _BackupBody extends StatelessWidget {
  final BackupState state;

  const _BackupBody({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final (line, lineColor) = switch (state) {
      BackupState(
        status: BackupStatus.checking ||
            BackupStatus.backingUp ||
            BackupStatus.autoBackingUp,
      ) =>
        (l10n.backupRunning, scheme.onSurfaceVariant),
      BackupState(status: BackupStatus.restoring) => (
        l10n.backupRestoring,
        scheme.onSurfaceVariant,
      ),
      BackupState(health: BackupHealth.offline, pending: true) => (
        l10n.backupWaiting,
        AppTone.warning.colors.color,
      ),
      BackupState(health: BackupHealth.failed) => (
        l10n.backupFailedLine,
        AppTone.danger.colors.color,
      ),
      BackupState(:final lastBackupAt?) => (
        l10n.backupLast(
          backupWhen(l10n, context.locale, lastBackupAt, today: state.today),
        ),
        AppTone.success.colors.color,
      ),
      _ => (l10n.backupNever, scheme.onSurfaceVariant),
    };
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s8,
        children: [
          Row(
            spacing: AppSpacing.s10,
            children: [
              Icon(
                AppIcons.backup,
                size: 22,
                color: AppTone.success.colors.color,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.backupTitle,
                        style: TS.bold15.copyWith(color: scheme.onSurface),
                      ),
                    ),
                    Text(line, style: TS.medium12.copyWith(color: lineColor)),
                    if (state.linked &&
                        state.pending &&
                        !state.isBusy &&
                        state.health != BackupHealth.offline)
                      Text(
                        l10n.backupUnsaved,
                        style: TS.regular12.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          Text(
            l10n.backupNote,
            style: TS.regular12.copyWith(color: scheme.onSurfaceVariant),
          ),
          _BackupButtons(state: state),
        ],
      ),
    );
  }
}

class _BackupButtons extends StatelessWidget {
  final BackupState state;

  const _BackupButtons({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final busy = state.isBusy;
    final backUp = CustomElevatedButton(
      variant: ButtonVariant.tonal,
      tone: AppTone.info,
      icon: AppIcons.backup,
      isLoading: _backUpRuns.contains(state.status),
      onPressed: busy ? null : () => context.read<BackupCubit>().backUp(),
      child: Text(l10n.backupNow),
    );
    final choose = CustomElevatedButton(
      variant: ButtonVariant.ghost,
      icon: AppIcons.restore,
      isLoading: _restoreRuns.contains(state.status),
      onPressed: busy ? null : () => context.read<BackupCubit>().chooseCopy(),
      child: Text(l10n.backupRestore),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final half = (constraints.maxWidth - AppSpacing.s12) / 2;
        if (_leastButtonWidth(context) > half) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.s8,
            children: [backUp, choose],
          );
        }
        return Row(
          spacing: AppSpacing.s12,
          children: [
            Expanded(child: backUp),
            Expanded(child: choose),
          ],
        );
      },
    );
  }

  double _leastButtonWidth(BuildContext context) {
    final l10n = context.l10n;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    var widest = 0.0;
    for (final label in [l10n.backupNow, l10n.backupRestore]) {
      for (final word in label.split(' ')) {
        painter
          ..text = TextSpan(text: word, style: TS.bold14)
          ..layout();
        widest = max(widest, painter.width);
      }
    }
    painter.dispose();
    return (widest +
            CustomElevatedButton.iconSize +
            AppSpacing.s8 +
            AppSpacing.s16 * 2)
        .ceilToDouble();
  }
}
