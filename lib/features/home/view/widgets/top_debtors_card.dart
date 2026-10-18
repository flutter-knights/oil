import 'package:flutter/material.dart';

import '../../../../app/theme/app_tone.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/divided_list.dart';
import '../../../../core/widgets/money_text.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../debts/model/statement.dart';

class TopDebtorsCard extends StatelessWidget {
  final List<Statement> debtors;
  final void Function(Statement) onOpen;

  const TopDebtorsCard({
    super.key,
    required this.debtors,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DividedList(
      header: SectionHeader(title: l10n.homeTopDebtors),
      children: [
        for (final debtor in debtors)
          AppListTile(
            title: debtor.customer.name,
            trailing: MoneyText(
              debtor.remaining,
              size: MoneySize.sm,
              tone: AppTone.danger,
            ),
            onTap: () => onOpen(debtor),
          ),
      ],
    );
  }
}
