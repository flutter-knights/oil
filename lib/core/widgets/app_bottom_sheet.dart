import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import 'custom_icon_button.dart';

class SheetDragHandle extends StatelessWidget {
  const SheetDragHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        margin: const EdgeInsetsDirectional.only(top: AppSpacing.s12),
        decoration: BoxDecoration(
          color: context.colorScheme.outlineVariant,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
      ),
    );
  }
}

class SheetHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final AppTone tone;
  final VoidCallback? onClose;
  final Widget? action;

  const SheetHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.tone = AppTone.neutral,
    this.onClose,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final colors = tone.colors;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.s20,
        AppSpacing.s14,
        AppSpacing.s20,
        0,
      ),
      child: Row(
        spacing: AppSpacing.s12,
        children: [
          if (icon != null)
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colors.container,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: colors.color),
            ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: TS.bold18.copyWith(color: scheme.onSurface),
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TS.regular13.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          ?action,
          if (onClose != null)
            CustomIconButton(
              icon: AppIcons.close,
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              style: CustomIconButtonStyle.plain,
              onTap: onClose,
            ),
        ],
      ),
    );
  }
}

class AppBottomSheet extends StatelessWidget {
  final Widget child;
  final String? title;
  final String? subtitle;
  final IconData? icon;
  final AppTone tone;
  final Widget? headerAction;
  final bool showClose;
  final bool showHandle;
  final Widget? footer;

  const AppBottomSheet({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.icon,
    this.tone = AppTone.neutral,
    this.headerAction,
    this.showClose = false,
    this.showHandle = true,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final heading = title;
    return Padding(
      padding: EdgeInsetsDirectional.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (showHandle) const SheetDragHandle(),
            if (heading != null)
              SheetHeader(
                title: heading,
                subtitle: subtitle,
                icon: icon,
                tone: tone,
                action: headerAction,
                onClose: showClose ? () => Navigator.of(context).pop() : null,
              ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.all(AppSpacing.s20),
                child: child,
              ),
            ),
            if (footer != null)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.s20,
                  0,
                  AppSpacing.s20,
                  AppSpacing.s16,
                ),
                child: footer,
              ),
          ],
        ),
      ),
    );
  }
}

Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool enableDrag = true,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    enableDrag: enableDrag,
    builder: builder,
  );
}
