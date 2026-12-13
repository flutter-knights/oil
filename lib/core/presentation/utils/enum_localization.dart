import '../../../l10n/gen/app_localizations.dart';
import '../../error/failures.dart';
import '../../error/field_error.dart';

extension FieldErrorLocalization on FieldError {
  String localized(AppLocalizations l10n) => switch (this) {
    FieldError.required => l10n.fieldRequired,
    FieldError.invalidNumber => l10n.fieldInvalidNumber,
    FieldError.tooLarge => l10n.fieldTooLarge,
    FieldError.aboveRemaining => l10n.fieldAboveRemaining,
    FieldError.aboveInvoiceRemaining => l10n.fieldAboveInvoiceRemaining,
    FieldError.barcodeTaken => l10n.fieldBarcodeTaken,
    FieldError.unknownBarcode => l10n.fieldUnknownBarcode,
    FieldError.addedRequired => l10n.fieldAddedRequired,
    FieldError.duplicateProduct => l10n.fieldDuplicateProduct,
    FieldError.duplicateName => l10n.fieldDuplicateName,
    FieldError.costAbovePrice => l10n.fieldCostAbovePrice,
    FieldError.priceBelowCost => l10n.fieldPriceBelowCost,
    FieldError.duplicateSupplier => l10n.fieldDuplicateSupplier,
    FieldError.aboveTotal => l10n.fieldAboveTotal,
    FieldError.aboveOwed => l10n.fieldAboveOwed,
  };
}

extension FailureLocalization on Failure {
  String localized(AppLocalizations l10n) => switch (this) {
    DatabaseFailure() => l10n.databaseError,
    NetworkFailure() || TimeoutFailure() => l10n.networkError,
    UnauthorizedFailure() => l10n.googleAccountError,
    IncompatibleBackupFailure() => l10n.backupIncompatible,
    InvalidBackupFailure() => l10n.backupInvalid,
    InvoiceClosedFailure() => l10n.invoiceClosed,
    _ => l10n.genericError,
  };
}
