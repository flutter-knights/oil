// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'محل الجنزوري للزيوت';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navSales => 'المبيعات';

  @override
  String get navProducts => 'المنتجات';

  @override
  String get navDebts => 'المديونيات';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageEnglish => 'English';

  @override
  String get retry => 'حاول تاني';

  @override
  String get searchHint => 'ابحث';

  @override
  String get clear => 'مسح';

  @override
  String get optional => 'اختياري';

  @override
  String get loading => 'جاري التحميل';

  @override
  String get genericError => 'حصلت مشكلة، حاول تاني';

  @override
  String get databaseError => 'حصلت مشكلة في بيانات المحل، حاول تاني';

  @override
  String get emptyTitle => 'لسه مفيش حاجة هنا';

  @override
  String get currencySymbol => 'ج.م';

  @override
  String moneySemantics(String amount) {
    return '$amount جنيه';
  }

  @override
  String get fieldRequired => 'مطلوب';

  @override
  String get fieldInvalidNumber => 'رقم مش صحيح';

  @override
  String get settingsGallery => 'معرض المكونات';

  @override
  String get increase => 'زوّد';

  @override
  String get decrease => 'قلّل';
}
