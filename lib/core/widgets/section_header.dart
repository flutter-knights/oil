import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? badge;
  final Widget? trailing;

  const SectionHeader({
    super.key,
    required this.title,
    this.badge,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final end = trailing;
    final heading = Row(
      mainAxisSize: end == null ? MainAxisSize.max : MainAxisSize.min,
      spacing: AppSpacing.s6,
      children: [
        Flexible(
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TS.bold15.copyWith(color: context.colorScheme.onSurface),
            ),
          ),
        ),
        ?badge,
      ],
    );
    if (end == null) return heading;
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.s8,
        runSpacing: AppSpacing.s4,
        children: [heading, end],
      ),
    );
  }
}
