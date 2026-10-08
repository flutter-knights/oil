import 'package:flutter/material.dart';

import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import '../utils/money.dart';
import 'money_text.dart';

enum MetricTileStyle { bordered, filled, tinted }

class MetricTile extends StatelessWidget {
  final String label;
  final String? value;
  final Money? money;
  final IconData? icon;
  final String? caption;
  final AppTone? tone;
  final MetricTileStyle style;
  final bool large;
  final bool inlineMoney;

  const MetricTile({
    super.key,
    required this.label,
    this.value,
    this.money,
    this.icon,
    this.caption,
    this.tone,
    this.style = MetricTileStyle.bordered,
    this.large = false,
    this.inlineMoney = false,
  }) : assert((value == null) != (money == null)),
       assert(style != MetricTileStyle.tinted || tone != null);

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final toneColors = tone?.colors;
    final tinted = style == MetricTileStyle.tinted;
    final labelColor = tinted
        ? toneColors!.onContainer
        : scheme.onSurfaceVariant;
    final valueColor = tinted
        ? toneColors!.onContainer
        : toneColors?.color ?? scheme.onSurface;
    final amount = money;
    final valueStyle = large ? TS.bold22 : TS.bold15;
    final valueWidget = amount != null
        ? MoneyText(
            amount,
            size: large ? MoneySize.md : MoneySize.sm,
            tone: tone,
            inlineStyle: inlineMoney ? valueStyle : null,
          )
        : Text(value!, style: valueStyle.copyWith(color: valueColor));
    return Container(
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: large ? AppSpacing.s12 : AppSpacing.s8,
        vertical: large ? AppSpacing.s12 : AppSpacing.s10,
      ),
      decoration: BoxDecoration(
        color: switch (style) {
          MetricTileStyle.bordered => scheme.surfaceContainer,
          MetricTileStyle.filled => scheme.surface,
          MetricTileStyle.tinted => toneColors!.container,
        },
        borderRadius: BorderRadius.circular(
          style == MetricTileStyle.bordered ? AppRadii.card : AppRadii.button,
        ),
        border: style == MetricTileStyle.bordered
            ? Border.all(color: scheme.outlineVariant)
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: large
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        spacing: large ? AppSpacing.s4 : AppSpacing.s2,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.s6,
            children: [
              if (icon != null) Icon(icon, size: 16, color: labelColor),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (large ? TS.regular12 : TS.regular11).copyWith(
                    color: labelColor,
                  ),
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: large
                ? AlignmentDirectional.centerStart
                : AlignmentDirectional.center,
            child: valueWidget,
          ),
          if (caption != null)
            Text(
              caption!,
              style: TS.regular11.copyWith(
                color: toneColors?.color ?? scheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}
