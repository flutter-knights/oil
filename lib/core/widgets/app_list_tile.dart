import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';

class AppListTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? meta;
  final Widget? badge;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool showChevron;

  const AppListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.meta,
    this.badge,
    this.leading,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.showChevron = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final mark = badge;
    final heading = Text(
      title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TS.semi14.copyWith(color: colors.onSurface),
    );
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: AppSpacing.s8),
        child: Row(
          spacing: AppSpacing.s10,
          children: [
            ?leading,
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.s2,
                children: [
                  if (mark == null)
                    heading
                  else
                    Row(
                      spacing: AppSpacing.s8,
                      children: [
                        Expanded(child: heading),
                        mark,
                      ],
                    ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: TS.regular12.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ?meta,
                ],
              ),
            ),
            ?trailing,
            if (onTap != null && showChevron)
              Icon(AppIcons.forward, size: 18, color: colors.onSurfaceVariant),
          ],
        ),
      ),
    );
    if (onTap == null && onLongPress == null) return row;
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: InkWell(onTap: onTap, onLongPress: onLongPress, child: row),
      ),
    );
  }
}
