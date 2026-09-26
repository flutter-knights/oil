import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';

class CustomEmptyView extends StatelessWidget {
  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;

  const CustomEmptyView({
    super.key,
    required this.title,
    this.message,
    this.icon = AppIcons.empty,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: AppSpacing.s20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.s8,
        children: [
          Icon(icon, size: 40, color: scheme.onSurfaceVariant),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TS.bold15.copyWith(color: scheme.onSurface),
          ),
          if (message != null)
            Text(
              message!,
              textAlign: TextAlign.center,
              style: TS.regular13.copyWith(color: scheme.onSurfaceVariant),
            ),
          ?action,
        ],
      ),
    );
  }
}
