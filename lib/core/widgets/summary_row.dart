import 'package:flutter/material.dart';

import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import '../utils/money.dart';
import 'money_text.dart';

class SummaryRow extends StatelessWidget {
  final String label;
  final Money amount;
  final AppTone tone;
  final Widget? badge;

  const SummaryRow({
    super.key,
    required this.label,
    required this.amount,
    this.tone = AppTone.neutral,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.s14,
          vertical: AppSpacing.s12,
        ),
        decoration: BoxDecoration(
          color: tone.colors.container,
          borderRadius: BorderRadius.circular(AppRadii.button),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s4,
          children: [
            Text(
              label,
              style: TS.bold14.copyWith(color: context.colorScheme.onSurface),
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s4,
              children: [
                ?badge,
                MoneyText(amount, tone: tone == AppTone.neutral ? null : tone),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
