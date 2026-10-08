import 'package:flutter/material.dart';

import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/money.dart';

class StruckPrice extends StatelessWidget {
  final Money amount;

  const StruckPrice({super.key, required this.amount});

  @override
  Widget build(BuildContext context) {
    final color = context.colorScheme.onSurfaceVariant;
    final formatted = AppFormat.money(amount);
    return Semantics(
      label: context.l10n.saleLinePriceWas(formatted),
      excludeSemantics: true,
      child: Text(
        formatted,
        style: TS.regular13.copyWith(
          color: color,
          decoration: TextDecoration.lineThrough,
          decorationColor: color,
        ),
      ),
    );
  }
}
