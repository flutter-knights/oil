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
          NavigationDestination(
            icon: const Icon(AppIcons.home),
            label: l10n.navHome,
          ),
          NavigationDestination(
            icon: const Icon(AppIcons.sales),
            label: l10n.navSales,
          ),
          NavigationDestination(
            icon: const Icon(AppIcons.products),
            label: l10n.navProducts,
          ),
          NavigationDestination(
            icon: const Icon(AppIcons.debts),
            label: l10n.navDebts,
          ),
          NavigationDestination(
            icon: const Icon(AppIcons.settings),
            label: l10n.navSettings,
          ),
        ],
      ),
    );
  }
}
