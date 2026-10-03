import 'package:flutter/material.dart';

import '../../../core/constants/locale_info.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/custom_empty_view.dart';
import '../../../core/widgets/scrollable_center.dart';

class ProductsView extends StatelessWidget {
  const ProductsView({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.navProducts,
      body: ScrollableCenter(
        child: CustomEmptyView(title: context.l10n.emptyTitle),
      ),
    );
  }
}
