import 'package:flutter/material.dart';

import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';

class CalloutPanel extends StatelessWidget {
  final AppTone tone;
  final String? title;
  final IconData? icon;
  final String? body;
  final Widget? child;
  final List<Widget> actions;

  const CalloutPanel({
    super.key,
    required this.tone,
    this.title,
    this.icon,
    this.body,
    this.child,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final colors = tone.colors;
    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: colors.container,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(AppRadii.button),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s8,
        children: [
          if (title != null)
            Row(
              spacing: AppSpacing.s8,
              children: [
                if (icon != null)
                  Icon(icon, size: 18, color: colors.onContainer),
                Expanded(
                  child: Text(
                    title!,
                    style: TS.bold13.copyWith(color: colors.onContainer),
                  ),
                ),
              ],
            ),
          if (body != null)
            Text(
              body!,
              style: TS.regular12.copyWith(
                color: context.colorScheme.onSurface,
              ),
            ),
          ?child,
          if (actions.isNotEmpty)
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: actions,
            ),
        ],
      ),
    );
  }
}
