import 'package:flutter/material.dart';

import '../../../core/constants/locale_info.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/custom_empty_view.dart';
import '../../../core/widgets/scrollable_center.dart';

class SalesView extends StatelessWidget {
  const SalesView({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.navSales,
      body: ScrollableCenter(
        child: CustomEmptyView(title: context.l10n.emptyTitle),
      ),
    );
  }
}
