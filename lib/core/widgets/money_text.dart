import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import '../constants/locale_info.dart';
import '../utils/app_format.dart';
import '../utils/money.dart';

enum MoneySize { sm, md, lg, xl, xxl }

class MoneyText extends StatelessWidget {
  final Money amount;
  final MoneySize size;
  final AppTone? tone;
  final TextStyle? inlineStyle;
  final String? symbol;

  const MoneyText(
    this.amount, {
    super.key,
    this.size = MoneySize.md,
    this.tone,
    this.inlineStyle,
    this.symbol,
  });

  static (TextStyle, TextStyle) _styles(MoneySize size) => switch (size) {
    MoneySize.sm => (TS.bold15, TS.regular11),
    MoneySize.md => (TS.bold22, TS.medium12),
    MoneySize.lg => (TS.bold24, TS.regular13),
    MoneySize.xl => (TS.bold28, TS.medium14),
    MoneySize.xxl => (TS.bold30, TS.medium14),
  };

  @override
  Widget build(BuildContext context) {
    final color = tone?.colors.color ?? context.colorScheme.onSurface;
    final formatted = AppFormat.money(amount);
    final currency = symbol ?? context.l10n.currencySymbol;
    final inline = inlineStyle;
    final Widget text;
    if (inline != null) {
      text = Text('$formatted $currency', style: inline.copyWith(color: color));
    } else {
      final (amountStyle, symbolStyle) = _styles(size);
      text = Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        spacing: AppSpacing.s4,
        children: [
          Text(formatted, style: amountStyle.copyWith(color: color)),
          Text(currency, style: symbolStyle.copyWith(color: color)),
        ],
      );
    }
    return Semantics(
      label: context.l10n.moneySemantics(formatted),
      excludeSemantics: true,
      child: text,
    );
  }
}
