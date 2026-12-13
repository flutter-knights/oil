import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../products/model/oil_change.dart';
import '../../../products/view/widgets/product_text.dart';
import '../../model/invoice.dart';
import '../../model/line_unit.dart';
import '../../model/reminder.dart';
import '../../model/sale_line.dart';
import '../../model/sale_summary.dart';
import '../../model/stock.dart';

enum SaleBadge { cash, debt, partial, paidOff, voided }

extension SaleSummaryText on SaleSummary {
  SaleBadge get badge {
    if (isVoided) return SaleBadge.voided;
    if (!isDebt) return SaleBadge.cash;
    if (paid.isZero) return SaleBadge.debt;
    return remaining.isZero ? SaleBadge.paidOff : SaleBadge.partial;
  }

  String badgeLabel(AppLocalizations l10n) => switch (badge) {
    SaleBadge.cash => l10n.saleBadgeCash,
    SaleBadge.debt => l10n.saleBadgeDebt,
    SaleBadge.partial => l10n.saleBadgePartial,
    SaleBadge.paidOff => l10n.saleBadgePaidOff,
    SaleBadge.voided => l10n.voidedBadge,
  };

  String subtitle(AppLocalizations l10n, String languageCode) =>
      l10n.saleSubtitle(id, AppFormat.time(createdAt, languageCode));

  String? paidLine(AppLocalizations l10n) => badge == SaleBadge.partial
      ? l10n.salePaidLine(AppFormat.money(paid), AppFormat.money(remaining))
      : null;

  String linesLabel(AppLocalizations l10n) => l10n.saleLines(lineCount);
}

extension SaleLineText on SaleLine {
  String quantityText(AppLocalizations l10n) {
    final quantity = switch (unit) {
      LineUnit.whole => switch (product.noun) {
        UnitNoun.bottle => l10n.saleLineBottles(count),
        UnitNoun.jerrycan => l10n.saleLineJerrycans(count),
        UnitNoun.piece => l10n.saleLinePieces(count),
      },
      LineUnit.liter => l10n.stockLoose(AppFormat.decimal(qty / 1000)),
    };
    return l10n.saleLineTimesPrice(quantity, AppFormat.money(unitPrice));
  }
}

extension InvoiceText on Invoice {
  String whatsappMessage(
    AppLocalizations ar,
    String shopName, {
    required DateTime today,
  }) {
    final name = AppFormat.isolate(customerName);
    final shop = AppFormat.isolate(shopName);
    final sum = AppFormat.money(total);
    final text = isDebt
        ? ar.whatsappDebtInvoice(
            name,
            id,
            shop,
            sum,
            AppFormat.money(remaining),
          )
        : ar.whatsappInvoice(name, id, shop, sum);
    final lines = [
      text,
      if (owesOnOthers) '*${ar.whatsappBalanceLine(AppFormat.money(owed))}*',
      for (final kind in OilKind.values)
        if (reminders[kind]?.remindOn case final day?
            when daysBetween(today, day) >= 0)
          (switch (kind) {
            OilKind.engine => ar.whatsappNextChange,
            OilKind.gearbox => ar.whatsappNextGearboxChange,
          })(AppFormat.dayMonth(day, 'ar')),
    ];
    return lines.join('\n');
  }
}

String shortageAmount(AppLocalizations l10n, Shortage shortage, int value) {
  final line = shortage.line;
  final size = value.abs();
  final amount = switch (line.unit) {
    LineUnit.whole => switch (line.product.noun) {
      UnitNoun.bottle => l10n.stockBottles(size),
      UnitNoun.jerrycan => l10n.stockJerrycans(size),
      UnitNoun.piece => l10n.stockPieces(size),
    },
    LineUnit.liter => l10n.shortageLitres(AppFormat.decimal(size / 1000)),
  };
  return value < 0 ? l10n.stockNegative(amount) : amount;
}

String shortageNote(AppLocalizations l10n, Shortage shortage) =>
    l10n.shortageNote(
      shortageAmount(l10n, shortage, shortage.available),
      shortageAmount(l10n, shortage, shortage.after),
    );
