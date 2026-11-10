import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../model/product.dart';
import '../../model/sale_mode.dart';

String autoName(
  AppLocalizations l10n,
  String brand,
  String grade,
  int sizeMl,
) => l10n.productAutoName(
  AppFormat.isolate('$brand $grade'),
  AppFormat.decimal(sizeMl / 1000),
);

enum UnitNoun { bottle, jerrycan, piece }

UnitNoun unitNoun(int sizeMl) => sizeMl == pieceSizeMl
    ? UnitNoun.piece
    : sizeMl <= 1000
    ? UnitNoun.bottle
    : UnitNoun.jerrycan;

extension ProductText on Product {
  UnitNoun get noun => unitNoun(sizeMl);

  String _litres(int ml) => AppFormat.decimal(ml / 1000);

  String title(AppLocalizations l10n) =>
      name ?? autoName(l10n, brand, grade, sizeMl);

  String sizedTitle(AppLocalizations l10n) => byPiece
      ? title(l10n)
      : l10n.productAutoName(
          AppFormat.isolate(name ?? '$brand $grade'),
          _litres(sizeMl),
        );

  String identity(AppLocalizations l10n) => usedOil
      ? byPiece
            ? l10n.usedPieceIdentity
            : l10n.usedOilIdentity(_litres(sizeMl))
      : byPiece
      ? l10n.pieceIdentity
      : l10n.productIdentity(
          AppFormat.isolate(brand),
          AppFormat.isolate(grade),
          _litres(sizeMl),
        );

  String saleModeBadge(AppLocalizations l10n) => byPiece
      ? l10n.saleModePiece
      : switch (saleMode) {
          SaleMode.whole => l10n.saleModeWhole,
          SaleMode.liter => l10n.saleModeLiter,
          SaleMode.both => l10n.saleModeBothBadge,
        };

  String stockLine(AppLocalizations l10n, [StockLevel? stock]) {
    final (:sealedQty, :looseMl) = stock ?? this.stock;
    String count(int n) => switch (noun) {
      UnitNoun.bottle => l10n.stockBottles(n),
      UnitNoun.jerrycan => l10n.stockJerrycans(n),
      UnitNoun.piece => l10n.stockPieces(n),
    };
    return [
      if (sealedQty < 0)
        l10n.stockNegative(count(-sealedQty))
      else
        count(sealedQty),
      if (looseMl < 0)
        l10n.stockNegativeLitres(_litres(-looseMl))
      else if (saleMode != SaleMode.whole || looseMl > 0)
        l10n.stockLoose(_litres(looseMl)),
      if (sealedQty < 0 || looseMl < 0) l10n.stockRecount,
    ].join(' · ');
  }

  String priceLine(AppLocalizations l10n) {
    final whole = wholePrice;
    final liter = literPrice;
    return [
      if (whole != null)
        switch (noun) {
          UnitNoun.bottle => l10n.priceBottle(AppFormat.money(whole)),
          UnitNoun.jerrycan => l10n.priceJerrycan(AppFormat.money(whole)),
          UnitNoun.piece => l10n.pricePiece(AppFormat.money(whole)),
        },
      if (liter != null) l10n.priceLitre(AppFormat.money(liter)),
    ].join(' · ');
  }
}
