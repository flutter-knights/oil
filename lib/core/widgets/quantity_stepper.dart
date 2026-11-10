import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import '../constants/locale_info.dart';
import '../utils/app_format.dart';
import 'custom_icon_button.dart';

class QuantityStepper extends StatelessWidget {
  final String semanticLabel;
  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int? max;
  final String? unit;
  final bool framed;
  final String Function(int value)? format;

  const QuantityStepper({
    super.key,
    required this.semanticLabel,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max,
    this.unit,
    this.framed = false,
    this.format,
  });

  String _label(int amount) {
    final number = format?.call(amount) ?? AppFormat.decimal(amount);
    return unit == null ? number : '$number $unit';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final upper = max;
    final canDecrease = value > min;
    final canIncrease = upper == null || value < upper;
    void decrease() => onChanged(value - 1);
    void increase() => onChanged(value + 1);
    final label = _label(value);
    final text = ExcludeSemantics(
      child: Text(label, style: TS.semi14.copyWith(color: scheme.onSurface)),
    );
    final row = Row(
      mainAxisSize: framed ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: framed
          ? MainAxisAlignment.spaceBetween
          : MainAxisAlignment.start,
      textDirection: TextDirection.ltr,
      children: [
        CustomIconButton(
          icon: AppIcons.remove,
          tooltip: context.l10n.decrease,
          size: 28,
          onTap: canDecrease ? decrease : null,
        ),
        if (framed)
          Flexible(
            child: FittedBox(fit: BoxFit.scaleDown, child: text),
          )
        else
          text,
        CustomIconButton(
          icon: AppIcons.add,
          tooltip: context.l10n.increase,
          size: 28,
          onTap: canIncrease ? increase : null,
        ),
      ],
    );
    return Semantics(
      container: true,
      label: semanticLabel,
      value: label,
      increasedValue: canIncrease ? _label(value + 1) : null,
      decreasedValue: canDecrease ? _label(value - 1) : null,
      onIncrease: canIncrease ? increase : null,
      onDecrease: canDecrease ? decrease : null,
      child: framed
          ? Stack(
              children: [
                PositionedDirectional(
                  top: AppSpacing.s4,
                  bottom: AppSpacing.s4,
                  start: 0,
                  end: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainer,
                      border: Border.all(color: scheme.outline),
                      borderRadius: BorderRadius.circular(AppRadii.field),
                    ),
                  ),
                ),
                row,
              ],
            )
          : row,
    );
  }
}
