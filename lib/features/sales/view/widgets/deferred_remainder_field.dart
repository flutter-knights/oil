import 'package:flutter/material.dart';

import '../../../../app/theme/app_radii.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/field_label.dart';

class DeferredRemainderField extends StatelessWidget {
  final String label;
  final Money amount;

  const DeferredRemainderField({
    super.key,
    required this.label,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppTone.danger.colors;
    final formatted = AppFormat.money(amount);
    return MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s4,
        children: [
          FieldLabel(label: label),
          Semantics(
            label: l10n.moneySemantics(formatted),
            excludeSemantics: true,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.s12,
              ),
              decoration: BoxDecoration(
                color: colors.container,
                borderRadius: BorderRadius.circular(AppRadii.field),
              ),
              child: Row(
                spacing: AppSpacing.s8,
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        formatted,
                        style: TS.bold15.copyWith(color: colors.color),
                      ),
                    ),
                  ),
                  Text(
                    l10n.currencySymbol,
                    style: TS.regular12.copyWith(color: colors.color),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
