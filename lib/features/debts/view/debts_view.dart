import 'package:flutter/material.dart';

import '../../../core/constants/locale_info.dart';
import '../../../core/widgets/custom_empty_view.dart';
import '../../../core/widgets/details_screen_scaffold.dart';
import '../../../core/widgets/scrollable_center.dart';

class DebtsView extends StatelessWidget {
  const DebtsView({super.key});

  @override
  Widget build(BuildContext context) {
    return DetailsScreenScaffold(
      title: context.l10n.navDebts,
      body: ScrollableCenter(
        child: CustomEmptyView(title: context.l10n.emptyTitle),
      ),
    );
  }
}
