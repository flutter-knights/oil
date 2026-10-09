import 'package:flutter/material.dart';

import '../../app/theme/app_tone.dart';
import '../../app/theme/typography_styles.dart';
import '../constants/locale_info.dart';

enum ButtonVariant { filled, tonal, ghost, text }

enum ButtonSize {
  compact(36),
  regular(40),
  xl(48);

  const ButtonSize(this.height);

  final double height;
}

class CustomElevatedButton extends StatelessWidget {
  static const iconSize = 18.0;

  final VoidCallback? onPressed;
  final Widget child;
  final IconData? icon;
  final ButtonVariant variant;
  final ButtonSize size;
  final AppTone? tone;
  final double? width;
  final bool isLoading;

  const CustomElevatedButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.icon,
    this.variant = ButtonVariant.filled,
    this.size = ButtonSize.regular,
    this.tone,
    this.width,
    this.isLoading = false,
  });

  TextStyle get _labelStyle => switch (size) {
    ButtonSize.compact => TS.bold13,
    ButtonSize.regular => TS.bold14,
    ButtonSize.xl => TS.bold15,
  };

  ButtonStyle get _style {
    final base = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(0, size.height)),
      textStyle: WidgetStatePropertyAll(_labelStyle),
      iconSize: const WidgetStatePropertyAll(iconSize),
    );
    final colors = tone?.colors;
    if (colors == null) return base;
    return switch (variant) {
      ButtonVariant.filled => base.merge(
        FilledButton.styleFrom(
          backgroundColor: colors.solid,
          foregroundColor: colors.onSolid,
        ),
      ),
      ButtonVariant.tonal => base.merge(
        FilledButton.styleFrom(
          backgroundColor: colors.container,
          foregroundColor: colors.onContainer,
          iconColor: colors.color,
        ),
      ),
      ButtonVariant.ghost => base,
      ButtonVariant.text => base.merge(
        TextButton.styleFrom(foregroundColor: colors.color),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final onTap = isLoading ? null : onPressed;
    final label = isLoading
        ? SizedBox.square(
            dimension: iconSize,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: context.l10n.loading,
            ),
          )
        : child;
    final leading = isLoading || icon == null ? null : Icon(icon);
    final style = _style;
    final button = switch (variant) {
      ButtonVariant.filled => FilledButton.icon(
        onPressed: onTap,
        style: style,
        icon: leading,
        label: label,
      ),
      ButtonVariant.tonal => FilledButton.tonalIcon(
        onPressed: onTap,
        style: style,
        icon: leading,
        label: label,
      ),
      ButtonVariant.ghost => OutlinedButton.icon(
        onPressed: onTap,
        style: style,
        icon: leading,
        label: label,
      ),
      ButtonVariant.text => TextButton.icon(
        onPressed: onTap,
        style: style,
        icon: leading,
        label: label,
      ),
    };
    return width == null ? button : SizedBox(width: width, child: button);
  }
}
