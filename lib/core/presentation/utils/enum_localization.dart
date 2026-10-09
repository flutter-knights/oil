import '../../../l10n/gen/app_localizations.dart';
import '../../error/failures.dart';
import '../../error/field_error.dart';

extension FieldErrorLocalization on FieldError {
  String localized(AppLocalizations l10n) => switch (this) {
    FieldError.required => l10n.fieldRequired,
    FieldError.invalidNumber => l10n.fieldInvalidNumber,
    FieldError.tooLarge => l10n.fieldTooLarge,
    FieldError.aboveRemaining => l10n.fieldAboveRemaining,
  };
}

extension FailureLocalization on Failure {
  String localized(AppLocalizations l10n) => switch (this) {
    DatabaseFailure() => l10n.databaseError,
    _ => l10n.genericError,
  };
}
