import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/presentation/utils/relative_day.dart';
import '../../../../core/utils/app_format.dart';
import '../../../backup/view_model/backup_state.dart';
import 'backup_status_chip.dart';

class HomeHeader extends StatelessWidget {
  final String shopName;
  final DateTime today;
  final BackupState backup;
  final VoidCallback onBackupTap;

  const HomeHeader({
    super.key,
    required this.shopName,
    required this.today,
    required this.backup,
    required this.onBackupTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final languageCode = context.locale;
    final scheme = context.colorScheme;
    final pill = switch (backup) {
      BackupState(linked: false) => l10n.backupPillOff,
      BackupState(isUploading: true) => l10n.backupPillRunning,
      BackupState(
        lastBackupAt: null,
        health: BackupHealth.offline || BackupHealth.failed,
      ) ||
      BackupState(
        health: BackupHealth.failed,
        pending: true,
      ) => l10n.backupPillFailed,
      BackupState(pending: true) => l10n.backupPillWaiting,
      BackupState(lastBackupAt: null) => l10n.backupPillOff,
      BackupState(:final lastBackupAt?) => l10n.backupPill(
        DateUtils.isSameDay(lastBackupAt, today)
            ? AppFormat.time(lastBackupAt, languageCode)
            : relativeDay(l10n, languageCode, lastBackupAt, today: today),
      ),
    };
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: ColoredBox(
        color: scheme.primary,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.s16,
              AppSpacing.s16,
              AppSpacing.s16,
              AppSpacing.s20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.s2,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.s12,
                    runSpacing: AppSpacing.s8,
                    children: [
                      Semantics(
                        namesRoute: switch (defaultTargetPlatform) {
                          TargetPlatform.android ||
                          TargetPlatform.fuchsia ||
                          TargetPlatform.linux ||
                          TargetPlatform.windows => true,
                          TargetPlatform.iOS || TargetPlatform.macOS => null,
                        },
                        header: true,
                        child: Text(
                          shopName,
                          style: TS.bold20.copyWith(color: scheme.onPrimary),
                        ),
                      ),
                      BackupStatusChip(label: pill, onTap: onBackupTap),
                    ],
                  ),
                ),
                Text(
                  AppFormat.date(today, languageCode),
                  style: TS.regular12.copyWith(color: scheme.onPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
