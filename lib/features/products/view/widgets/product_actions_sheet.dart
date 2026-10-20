import 'package:flutter/material.dart';

import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../model/product.dart';
import 'product_text.dart';

enum ProductAction { edit, restock, recount, stop, reactivate }

Future<ProductAction?> showProductActionsSheet(
  BuildContext context,
  Product product,
) {
  final l10n = context.l10n;
  return showAppBottomSheet<ProductAction>(
    context: context,
    builder: (sheetContext) {
      void pop(ProductAction action) => Navigator.of(sheetContext).pop(action);
      final stocked = !product.usedOil && !product.isStopped;
      return AppBottomSheet(
        title: product.title(l10n),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppListTile(
              title: l10n.editProductTitle,
              showChevron: false,
              onTap: () => pop(ProductAction.edit),
            ),
            if (stocked)
              AppListTile(
                title: l10n.restock,
                showChevron: false,
                onTap: () => pop(ProductAction.restock),
              ),
            if (stocked)
              AppListTile(
                title: l10n.recountTitle,
                showChevron: false,
                onTap: () => pop(ProductAction.recount),
              ),
            if (product.isStopped)
              AppListTile(
                title: l10n.reactivateProduct,
                showChevron: false,
                onTap: () => pop(ProductAction.reactivate),
              )
            else
              AppListTile(
                title: l10n.stopProduct,
                showChevron: false,
                onTap: () => pop(ProductAction.stop),
              ),
          ],
        ),
      );
    },
  );
}
