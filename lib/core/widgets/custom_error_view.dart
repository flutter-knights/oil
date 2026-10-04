import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import '../constants/locale_info.dart';
import 'custom_elevated_button.dart';

class CustomErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final IconData icon;

  const CustomErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    this.icon = AppIcons.error,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: AppSpacing.s20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.s12,
        children: [
          Icon(icon, size: 40, color: scheme.error),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TS.regular13.copyWith(color: scheme.onSurfaceVariant),
          ),
          CustomElevatedButton(
            variant: ButtonVariant.text,
            icon: AppIcons.restore,
            onPressed: onRetry,
            child: Text(context.l10n.retry),
          ),
        ],
      ),
    );
  }
}
