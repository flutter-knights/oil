import 'package:flutter/material.dart';

import '../../../../app/theme/app_tone.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/money_text.dart';
import '../../model/statement.dart';
import 'debt_text.dart';

class DebtorTile extends StatelessWidget {
  final Statement statement;
  final VoidCallback onTap;

  const DebtorTile({super.key, required this.statement, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppListTile(
      title: statement.customer.name,
      badge: statement.customer.phone == null
          ? CustomBadge(text: l10n.noPhone, tone: AppTone.neutral)
          : null,
      subtitle: statement.debtorSubtitle(l10n),
      trailing: MoneyText(
        statement.remaining,
        size: MoneySize.sm,
        tone: AppTone.danger,
      ),
      onTap: onTap,
    );
  }
}
