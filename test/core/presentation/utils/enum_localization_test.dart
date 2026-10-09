import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/presentation/utils/enum_localization.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  test('field errors localize in Arabic', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    expect(FieldError.required.localized(l10n), 'مطلوب');
    expect(FieldError.invalidNumber.localized(l10n), 'رقم مش صحيح');
    expect(FieldError.tooLarge.localized(l10n), 'لازم يكون أقل من الإجمالي');
    expect(FieldError.aboveRemaining.localized(l10n), 'أكبر من المتبقي عليه');
  });

  test('field errors localize in English', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(FieldError.required.localized(l10n), 'Required');
    expect(FieldError.invalidNumber.localized(l10n), 'Enter a valid number');
    expect(FieldError.tooLarge.localized(l10n), 'Must be less than the total');
    expect(
      FieldError.aboveRemaining.localized(l10n),
      'More than the customer owes',
    );
  });

  test('money is spoken with the currency name', () {
    expect(
      lookupAppLocalizations(const Locale('ar')).moneySemantics('12,400'),
      '12,400 جنيه',
    );
    expect(
      lookupAppLocalizations(const Locale('en')).moneySemantics('12,400'),
      '12,400 pounds',
    );
  });

  test('failures localize by type', () {
    final ar = lookupAppLocalizations(const Locale('ar'));
    final en = lookupAppLocalizations(const Locale('en'));

    expect(const DatabaseFailure('x').localized(ar), ar.databaseError);
    expect(const DatabaseFailure('x').localized(en), en.databaseError);
    expect(const UnknownFailure('x').localized(ar), ar.genericError);
  });
}
