import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import 'custom_icon_button.dart';
import 'section_card.dart';

class PeriodNavigator extends StatelessWidget {
  final String title;
  final String subtitle;
  final String previousTooltip;
  final String nextTooltip;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;

  const PeriodNavigator({
    super.key,
    required this.title,
    required this.subtitle,
    required this.previousTooltip,
    required this.nextTooltip,
    required this.onPrevious,
    this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return SectionCard(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
      child: Row(
        children: [
          CustomIconButton(
            icon: AppIcons.back,
            tooltip: previousTooltip,
            style: CustomIconButtonStyle.neutral,
            onTap: onPrevious,
          ),
          Expanded(
            child: MergeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TS.bold15.copyWith(color: scheme.onSurface),
                  ),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: TS.regular12.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          CustomIconButton(
            icon: AppIcons.forward,
            tooltip: nextTooltip,
            style: CustomIconButtonStyle.neutral,
            onTap: onNext,
          ),
        ],
      ),
    );
  }
}
