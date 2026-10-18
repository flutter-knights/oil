import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/color_scheme.dart';
import 'custom_elevated_button.dart';

class FormFooter extends StatelessWidget {
  final VoidCallback? onPrimary;
  final String primaryLabel;
  final IconData? primaryIcon;
  final VoidCallback? onSecondary;
  final String? secondaryLabel;
  final IconData? secondaryIcon;
  final Widget? leading;
  final Widget? caption;
  final bool isLoading;
  final AppTone? primaryTone;
  final bool decorated;

  const FormFooter({
    super.key,
    required this.onPrimary,
    required this.primaryLabel,
    this.primaryIcon,
    this.onSecondary,
    this.secondaryLabel,
    this.secondaryIcon,
    this.leading,
    this.caption,
    this.isLoading = false,
    this.primaryTone,
    this.decorated = true,
  });

  @override
  Widget build(BuildContext context) {
    final secondary = secondaryLabel;
    final note = caption;
    final button = CustomElevatedButton(
      onPressed: onPrimary,
      icon: primaryIcon,
      size: ButtonSize.xl,
      tone: primaryTone,
      isLoading: isLoading,
      width: leading == null ? double.infinity : null,
      child: Text(primaryLabel),
    );
    final primary = note == null
        ? button
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: AppSpacing.s4,
            children: [note, button],
          );
    final Widget content;
    if (leading != null) {
      content = LayoutBuilder(
        builder: (context, constraints) => Row(
          spacing: AppSpacing.s10,
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                heightFactor: 1,
                child: FittedBox(fit: BoxFit.scaleDown, child: leading),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: constraints.maxWidth * 0.65,
              ),
              child: primary,
            ),
          ],
        ),
      );
    } else if (secondary != null) {
      content = Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: AppSpacing.s10,
        children: [
          Expanded(child: primary),
          Expanded(
            child: CustomElevatedButton(
              variant: ButtonVariant.ghost,
              size: ButtonSize.xl,
              icon: secondaryIcon,
              width: double.infinity,
              onPressed: isLoading ? null : onSecondary,
              child: Text(secondary),
            ),
          ),
        ],
      );
    } else {
      content = primary;
    }
    if (!decorated) return content;
    final scheme = context.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.s16,
            vertical: AppSpacing.s12,
          ),
          child: content,
        ),
      ),
    );
  }
}
