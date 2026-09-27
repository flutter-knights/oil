import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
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

  const QuantityStepper({
    super.key,
    required this.semanticLabel,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max,
    this.unit,
  });

  String _label(int amount) {
    final number = AppFormat.decimal(amount);
    return unit == null ? number : '$number $unit';
  }

  @override
  Widget build(BuildContext context) {
    final upper = max;
    final canDecrease = value > min;
    final canIncrease = upper == null || value < upper;
    void decrease() => onChanged(value - 1);
    void increase() => onChanged(value + 1);
    final label = _label(value);
    return Semantics(
      container: true,
      label: semanticLabel,
      value: label,
      increasedValue: canIncrease ? _label(value + 1) : null,
      decreasedValue: canDecrease ? _label(value - 1) : null,
      onIncrease: canIncrease ? increase : null,
      onDecrease: canDecrease ? decrease : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: TextDirection.ltr,
        children: [
          CustomIconButton(
            icon: AppIcons.remove,
            tooltip: context.l10n.decrease,
            size: 28,
            onTap: canDecrease ? decrease : null,
          ),
          ExcludeSemantics(
            child: Text(
              label,
              style: TS.semi14.copyWith(color: context.colorScheme.onSurface),
            ),
          ),
          CustomIconButton(
            icon: AppIcons.add,
            tooltip: context.l10n.increase,
            size: 28,
            onTap: canIncrease ? increase : null,
          ),
        ],
      ),
    );
  }
}
