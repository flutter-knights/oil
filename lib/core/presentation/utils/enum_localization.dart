import '../../../l10n/gen/app_localizations.dart';
import '../../error/field_error.dart';

extension FieldErrorLocalization on FieldError {
  String localized(AppLocalizations l10n) => switch (this) {
    FieldError.required => l10n.fieldRequired,
    FieldError.invalidNumber => l10n.fieldInvalidNumber,
  };
}
