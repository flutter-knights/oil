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
    return Row(
      children: [
        Expanded(
          child: Row(
            spacing: AppSpacing.s6,
            children: [
              Flexible(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TS.bold15.copyWith(
                      color: context.colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
              ?badge,
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}
