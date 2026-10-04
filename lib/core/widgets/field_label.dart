import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import '../constants/locale_info.dart';
import 'custom_badge.dart';

class FieldLabel extends StatelessWidget {
  final String label;
  final bool isRequired;
  final bool isOptional;

  const FieldLabel({
    super.key,
    required this.label,
    this.isRequired = false,
    this.isOptional = false,
  });

  static String spoken(
    BuildContext context,
    String label, {
    bool isRequired = false,
    bool isOptional = false,
  }) {
    final l10n = context.l10n;
    return [
      label,
      if (isRequired) l10n.fieldRequired,
      if (isOptional) l10n.optional,
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: spoken(
        context,
        label,
        isRequired: isRequired,
        isOptional: isOptional,
      ),
      excludeSemantics: true,
      child: Row(
        spacing: AppSpacing.s4,
        children: [
          Flexible(
            child: Text(
              label,
              style: TS.medium12.copyWith(
                color: context.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          if (isRequired)
            Text(
              '*',
              style: TS.medium12.copyWith(color: AppTone.danger.colors.color),
            ),
          if (isOptional)
            CustomBadge(text: context.l10n.optional, tone: AppTone.neutral),
        ],
      ),
    );
  }
}
