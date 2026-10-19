import 'package:flutter/material.dart';

import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../model/product.dart';
import 'product_text.dart';

enum ProductAction { edit, restock, recount, stop }

Future<ProductAction?> showProductActionsSheet(
  BuildContext context,
  Product product,
) {
  final l10n = context.l10n;
  return showAppBottomSheet<ProductAction>(
    context: context,
    builder: (sheetContext) => AppBottomSheet(
      title: product.title(l10n),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppListTile(
            title: l10n.editProductTitle,
            showChevron: false,
            onTap: () => Navigator.of(sheetContext).pop(ProductAction.edit),
          ),
          if (!product.usedOil)
            AppListTile(
              title: l10n.restock,
              showChevron: false,
              onTap: () =>
                  Navigator.of(sheetContext).pop(ProductAction.restock),
            ),
          if (!product.usedOil)
            AppListTile(
              title: l10n.recountTitle,
              showChevron: false,
              onTap: () =>
                  Navigator.of(sheetContext).pop(ProductAction.recount),
            ),
          AppListTile(
            title: l10n.stopProduct,
            showChevron: false,
            onTap: () => Navigator.of(sheetContext).pop(ProductAction.stop),
          ),
        ],
      ),
    ),
  );
}
