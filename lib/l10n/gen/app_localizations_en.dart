// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'El Ganzory Oil Shop';

  @override
  String get navHome => 'Home';

  @override
  String get navSales => 'Sales';

  @override
  String get navProducts => 'Products';

  @override
  String get navDebts => 'Debts';

  @override
  String get navSettings => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get retry => 'Try again';

  @override
  String get searchHint => 'Search';

  @override
  String get clear => 'Clear';

  @override
  String get optional => 'Optional';

  @override
  String get loading => 'Loading';

  @override
  String get genericError => 'Something went wrong. Try again.';

  @override
  String get databaseError => 'Couldn\'t reach the shop\'s data. Try again.';

  @override
  String get emptyTitle => 'Nothing here yet';

  @override
  String get currencySymbol => 'EGP';

  @override
  String moneySemantics(String amount) {
    return '$amount pounds';
  }

  @override
  String get fieldRequired => 'Required';

  @override
  String get fieldInvalidNumber => 'Enter a valid number';

  @override
  String get settingsGallery => 'Widget gallery';

  @override
  String get increase => 'Increase';

  @override
  String get decrease => 'Decrease';
}
