import 'package:flutter/material.dart';

import '../../app/theme/app_tone.dart';
import '../../app/theme/color_scheme.dart';

enum CustomIconButtonStyle { soft, filled, neutral, outlined, plain }

class CustomIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final CustomIconButtonStyle style;
  final AppTone? tone;
  final double size;

  const CustomIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.style = CustomIconButtonStyle.soft,
    this.tone,
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final colors = (tone ?? AppTone.info).colors;
    final background = switch (style) {
      CustomIconButtonStyle.soft => colors.container,
      CustomIconButtonStyle.filled => colors.solid,
      CustomIconButtonStyle.neutral => scheme.surface,
      CustomIconButtonStyle.outlined => scheme.surfaceContainer,
      CustomIconButtonStyle.plain => Colors.transparent,
    };
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        fixedSize: Size.square(size),
        minimumSize: Size.square(size),
        padding: EdgeInsets.zero,
        iconSize: size < 32
            ? 16
            : style == CustomIconButtonStyle.outlined
            ? 20
            : 18,
        backgroundColor: background,
        disabledBackgroundColor: style == CustomIconButtonStyle.filled
            ? scheme.surface
            : background,
        foregroundColor: switch (style) {
          CustomIconButtonStyle.soft => colors.onContainer,
          CustomIconButtonStyle.filled => colors.onSolid,
          CustomIconButtonStyle.neutral => scheme.onSurface,
          CustomIconButtonStyle.outlined =>
            tone?.colors.color ?? scheme.onSurface,
          CustomIconButtonStyle.plain => scheme.onSurfaceVariant,
        },
        disabledForegroundColor: scheme.outline,
        side: style == CustomIconButtonStyle.outlined
            ? BorderSide(color: scheme.outline)
            : null,
      ),
    );
  }
}
