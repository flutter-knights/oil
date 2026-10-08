import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../model/sale_summary.dart';

enum SaleBadge { cash, debt, partial }

extension SaleSummaryText on SaleSummary {
  SaleBadge get badge {
    if (!isDebt) return SaleBadge.cash;
    return paid.isZero ? SaleBadge.debt : SaleBadge.partial;
  }

  String badgeLabel(AppLocalizations l10n) => switch (badge) {
    SaleBadge.cash => l10n.saleBadgeCash,
    SaleBadge.debt => l10n.saleBadgeDebt,
    SaleBadge.partial => l10n.saleBadgePartial,
  };

  String subtitle(AppLocalizations l10n, String languageCode) =>
      l10n.saleSubtitle(id, AppFormat.time(createdAt, languageCode));

  String? paidLine(AppLocalizations l10n) => badge == SaleBadge.partial
      ? l10n.salePaidLine(AppFormat.money(paid), AppFormat.money(remaining))
      : null;

  String linesLabel(AppLocalizations l10n) => l10n.saleLines(lineCount);
}
