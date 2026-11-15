import '../../../../core/presentation/utils/relative_day.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/utils/money.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../model/debt_invoice.dart';
import '../../model/payment.dart';
import '../../model/statement.dart';

extension StatementText on Statement {
  String debtorSubtitle(AppLocalizations l10n) {
    final invoices = l10n.invoiceCount(open.length);
    final phone = customer.phone;
    return phone == null
        ? invoices
        : l10n.debtorSubtitle(AppFormat.isolate(phone), invoices);
  }

  String? lastPaymentText(
    AppLocalizations l10n,
    String languageCode,
    DateTime today,
  ) {
    final paidAt = lastPaymentAt;
    return paidAt == null
        ? null
        : l10n.lastPayment(
            relativeDay(l10n, languageCode, paidAt, today: today),
          );
  }

  String recordSubtitle(AppLocalizations l10n) => l10n.recordPaymentSubtitle(
    AppFormat.isolate(customer.name),
    AppFormat.money(remaining),
  );

  String whatsappMessage(
    AppLocalizations ar,
    String shopName, {
    String? plate,
  }) {
    final name = AppFormat.isolate(customer.name);
    final shop = AppFormat.isolate(shopName);
    if (plate != null) {
      return ar.whatsappStatementPlate(
        name,
        AppFormat.isolate(plate),
        shop,
        AppFormat.money(remainingOn(plate)),
      );
    }
    return remaining.isZero
        ? ar.whatsappStatementSettled(name, shop)
        : ar.whatsappStatement(name, shop, AppFormat.money(remaining));
  }
}

extension DebtInvoiceText on DebtInvoice {
  String footer(AppLocalizations l10n, String languageCode, DateTime today) {
    final latest = this.latest;
    return latest == null
        ? l10n.invoiceNoPayments
        : l10n.invoiceLatestPayment(
            AppFormat.money(latest.amount),
            relativeDay(l10n, languageCode, latest.paidAt, today: today),
          );
  }

  String paidOffSubtitle(AppLocalizations l10n, String languageCode) =>
      l10n.paidOffSubtitle(
        AppFormat.dayMonthYear(createdAt, languageCode),
        [
          if (isOpening) l10n.openingDebt,
          if (plate.isNotEmpty) l10n.plateLabel(AppFormat.isolate(plate)),
        ].join(' · '),
      );

  String allocationSubtitle(
    AppLocalizations l10n,
    String languageCode,
    DateTime today,
  ) => l10n.allocationSubtitle(
    isOpening
        ? '${l10n.openingDebt} · ${AppFormat.dayMonthYear(createdAt, languageCode)}'
        : relativeDay(l10n, languageCode, createdAt, today: today),
    AppFormat.money(remaining),
  );
}

extension PaymentText on Payment {
  String title(AppLocalizations l10n, String languageCode, DateTime today) =>
      l10n.paymentTitle(
        AppFormat.money(amount),
        relativeDay(l10n, languageCode, createdAt, today: today),
      );

  String allocationsLine(AppLocalizations l10n) => switch (allocations) {
    [final only] => l10n.paymentSingleAllocation(only.saleId),
    _ =>
      allocations
          .map(
            (allocation) => l10n.paymentAllocation(
              AppFormat.money(allocation.amount),
              allocation.saleId,
            ),
          )
          .join(' · '),
  };
}

String collectionMessage(
  AppLocalizations l10n,
  Money amount,
  List<int> closed,
) {
  final paid = AppFormat.money(amount);
  return switch (closed) {
    [] => l10n.collectionSaved(paid),
    [final id] => l10n.collectionSavedClosedOne(paid, id),
    _ => l10n.collectionSavedClosedMany(paid, closed.length),
  };
}
