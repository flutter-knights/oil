import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/color_scheme.dart';
import '../constants/locale_info.dart';

class CustomBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onDestinationTap;

  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onDestinationTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: context.colorScheme.outlineVariant),
        ),
      ),
      child: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onDestinationTap,
        destinations: [
          for (final (icon, label) in [
            (AppIcons.home, l10n.navHome),
            (AppIcons.sales, l10n.navSales),
            (AppIcons.products, l10n.navProducts),
            (AppIcons.debts, l10n.navDebts),
            (AppIcons.settings, l10n.navSettings),
          ])
            NavigationDestination(icon: Icon(icon), label: label),
        ],
      ),
    );
  }
}
