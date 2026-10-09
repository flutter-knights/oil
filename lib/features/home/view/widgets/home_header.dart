import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';

class HomeHeader extends StatelessWidget {
  final DateTime today;

  const HomeHeader({super.key, required this.today});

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
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            AppSpacing.s16,
            MediaQuery.paddingOf(context).top + AppSpacing.s16,
            AppSpacing.s16,
            AppSpacing.s20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.s2,
            children: [
              Semantics(
                header: true,
                child: Text(
                  context.l10n.appTitle,
                  style: TS.bold20.copyWith(color: scheme.onPrimary),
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
    );
  }
}
