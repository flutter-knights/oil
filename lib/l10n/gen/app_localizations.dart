import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// Application title shown in the OS task switcher
  ///
  /// In ar, this message translates to:
  /// **'محل الجنزوري للزيوت'**
  String get appTitle;

  /// Bottom navigation label for the home tab
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get navHome;

  /// Bottom navigation label for the sales tab
  ///
  /// In ar, this message translates to:
  /// **'المبيعات'**
  String get navSales;

  /// Bottom navigation label for the products tab
  ///
  /// In ar, this message translates to:
  /// **'المنتجات'**
  String get navProducts;

  /// Bottom navigation label for the customer debts tab
  ///
  /// In ar, this message translates to:
  /// **'المديونيات'**
  String get navDebts;

  /// Bottom navigation label for the settings tab
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get navSettings;

  /// Label of the language row in settings
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get settingsLanguage;

  /// Name of the Arabic language, always written in Arabic
  ///
  /// In ar, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// Name of the English language, always written in English
  ///
  /// In ar, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Button that retries a failed load
  ///
  /// In ar, this message translates to:
  /// **'حاول تاني'**
  String get retry;

  /// Default placeholder of a search field
  ///
  /// In ar, this message translates to:
  /// **'ابحث'**
  String get searchHint;

  /// Tooltip of the button that clears a search field
  ///
  /// In ar, this message translates to:
  /// **'مسح'**
  String get clear;

  /// Chip beside the label of an optional form field
  ///
  /// In ar, this message translates to:
  /// **'اختياري'**
  String get optional;

  /// Screen-reader label of a loading spinner
  ///
  /// In ar, this message translates to:
  /// **'جاري التحميل'**
  String get loading;

  /// Message shown when an operation fails for an unknown reason
  ///
  /// In ar, this message translates to:
  /// **'حصلت مشكلة، حاول تاني'**
  String get genericError;

  /// Snackbar or error view text when the local database fails
  ///
  /// In ar, this message translates to:
  /// **'حصلت مشكلة في بيانات المحل، حاول تاني'**
  String get databaseError;

  /// Title of an empty list or screen
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش حاجة هنا'**
  String get emptyTitle;

  /// Symbol shown after money amounts until the currency setting exists
  ///
  /// In ar, this message translates to:
  /// **'ج.م'**
  String get currencySymbol;

  /// How a screen reader speaks a money amount
  ///
  /// In ar, this message translates to:
  /// **'{amount} جنيه'**
  String moneySemantics(String amount);

  /// Error under an empty required field, also spoken after a required label
  ///
  /// In ar, this message translates to:
  /// **'مطلوب'**
  String get fieldRequired;

  /// Error under a numeric field that does not hold a number
  ///
  /// In ar, this message translates to:
  /// **'رقم مش صحيح'**
  String get fieldInvalidNumber;

  /// Debug-only settings row that opens the widget gallery
  ///
  /// In ar, this message translates to:
  /// **'معرض المكونات'**
  String get settingsGallery;

  /// Tooltip of a stepper's plus button
  ///
  /// In ar, this message translates to:
  /// **'زوّد'**
  String get increase;

  /// Tooltip of a stepper's minus button
  ///
  /// In ar, this message translates to:
  /// **'قلّل'**
  String get decrease;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
