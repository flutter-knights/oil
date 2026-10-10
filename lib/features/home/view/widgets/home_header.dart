import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import 'backup_status_chip.dart';

class HomeHeader extends StatelessWidget {
  final String shopName;
  final DateTime today;
  final DateTime? lastBackupAt;

  const HomeHeader({
    super.key,
    required this.shopName,
    required this.today,
    this.lastBackupAt,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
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
                      if (lastBackupAt case final at?)
                        BackupStatusChip(at: at, today: today),
                    ],
                  ),
                ),
                Text(
                  AppFormat.date(today, context.locale),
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
