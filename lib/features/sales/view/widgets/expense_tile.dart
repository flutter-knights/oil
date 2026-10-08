import 'package:flutter/material.dart';

import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/money_text.dart';
import '../../model/expense.dart';

class ExpenseTile extends StatelessWidget {
  final Expense expense;
  final VoidCallback onTap;

  const ExpenseTile({super.key, required this.expense, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppListTile(
      title: expense.title ?? context.l10n.expenseUntitled,
      subtitle: AppFormat.time(expense.spentAt, context.locale),
      trailing: MoneyText(
        expense.amount,
        tone: AppTone.danger,
        inlineStyle: TS.bold14,
      ),
      onTap: onTap,
    );
  }
}
