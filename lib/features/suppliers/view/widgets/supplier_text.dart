import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../model/supplier_payment.dart';

String supplierDay(
  DateTime day,
  String languageCode, {
  required DateTime today,
  bool withYear = false,
}) => withYear || day.year != today.year
    ? AppFormat.dayMonthYear(day, languageCode)
    : AppFormat.dayMonth(day, languageCode);

String supplierInvoiceName(
  AppLocalizations l10n,
  String languageCode, {
  required DateTime day,
  required bool isOpening,
  required DateTime today,
}) => isOpening
    ? l10n.supplierOpeningTitle
    : l10n.supplierInvoiceTitle(supplierDay(day, languageCode, today: today));

String supplierSharesLine(
  AppLocalizations l10n,
  String languageCode,
  SupplierPayment payment, {
  required DateTime today,
}) {
  String day(SupplierShare share) =>
      supplierDay(share.invoiceAt, languageCode, today: today);
  return switch (payment.shares) {
    [final only] =>
      only.isOpening
          ? l10n.supplierShareOnOpening
          : l10n.supplierShareOn(day(only)),
    final shares =>
      shares
          .map(
            (share) => share.isOpening
                ? l10n.supplierShareLineOpening(AppFormat.money(share.amount))
                : l10n.supplierShareLine(
                    AppFormat.money(share.amount),
                    day(share),
                  ),
          )
          .join('\n'),
  };
}
