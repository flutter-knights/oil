import '../../../../l10n/gen/app_localizations.dart';
import '../../model/export_kind.dart';

extension ExportKindText on ExportKind {
  String label(AppLocalizations l10n) => switch (this) {
    ExportKind.stock => l10n.exportStock,
    ExportKind.shortages => l10n.exportShortages,
    ExportKind.customers => l10n.homeCustomers,
    ExportKind.sales => l10n.navSales,
    ExportKind.profits => l10n.exportProfits,
  };
}
