import 'package:flutter/material.dart';

import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/typography_styles.dart';

class CustomBadge extends StatelessWidget {
  final String text;
  final AppTone tone;
  final bool solid;
  final IconData? icon;

  const CustomBadge({
    super.key,
    required this.text,
    required this.tone,
    this.solid = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = tone.colors;
    final foreground = solid ? colors.onSolid : colors.onContainer;
    return Container(
      constraints: const BoxConstraints(minHeight: 20),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s8,
        vertical: AppSpacing.s2,
      ),
      decoration: BoxDecoration(
        color: solid ? colors.solid : colors.container,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.s4,
        children: [
          if (icon != null) Icon(icon, size: 12, color: foreground),
          Flexible(
            child: Text(text, style: TS.semi11.copyWith(color: foreground)),
          ),
        ],
      ),
    );
  }
}
