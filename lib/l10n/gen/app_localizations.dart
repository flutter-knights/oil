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

  /// The app's name: the task switcher, the error page, and the shop name until settings load
  ///
  /// In ar, this message translates to:
  /// **'محل الجنزوري للزيوت'**
  String get appTitle;

  /// Bottom navigation label for the home tab
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get navHome;

  /// Bottom navigation label for the sales tab, the sales file's name, and the profits screen's figure for the period's total sales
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

  /// Symbol shown after money amounts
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

  /// Error under the amount paid now on a deferred sale when it is not below the invoice total
  ///
  /// In ar, this message translates to:
  /// **'لازم يكون أقل من الإجمالي'**
  String get fieldTooLarge;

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

  /// Search field hint on the products tab
  ///
  /// In ar, this message translates to:
  /// **'ابحث بالاسم أو الماركة أو اللزوجة'**
  String get productsSearchHint;

  /// Products tab action and the new-product screen title
  ///
  /// In ar, this message translates to:
  /// **'منتج جديد'**
  String get newProduct;

  /// Products tab when the shop has no products
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش منتجات'**
  String get productsEmpty;

  /// A search that matches nothing
  ///
  /// In ar, this message translates to:
  /// **'مفيش نتايج'**
  String get noResults;

  /// Sale mode: sold only as sealed containers
  ///
  /// In ar, this message translates to:
  /// **'جركن بس'**
  String get saleModeWhole;

  /// Sale mode: sold only by the litre
  ///
  /// In ar, this message translates to:
  /// **'سايب بس'**
  String get saleModeLiter;

  /// Product-row badge for a product sold both ways
  ///
  /// In ar, this message translates to:
  /// **'جركن + لتر'**
  String get saleModeBothBadge;

  /// A product's name when none was typed
  ///
  /// In ar, this message translates to:
  /// **'{brandGrade} — {litres} لتر'**
  String productAutoName(String brandGrade, String litres);

  /// Brand, grade and size under a product's name
  ///
  /// In ar, this message translates to:
  /// **'{brand} · {grade} · {litres} لتر'**
  String productIdentity(String brand, String grade, String litres);

  /// Size under used oil's name on the products tab, in place of brand and grade
  ///
  /// In ar, this message translates to:
  /// **'{litres} لتر · من غير مخزون'**
  String usedOilIdentity(String litres);

  /// Line under a used product (used oil, used filters) on the products tab, in place of brand, grade and size
  ///
  /// In ar, this message translates to:
  /// **'هالك · من غير مخزون'**
  String get usedIdentity;

  /// Sealed stock of a product larger than 1 L
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{0 جركن} =1{جركن واحد} =2{جركنين} few{{count} جراكن} many{{count} جركن} other{{count} جركن}}'**
  String stockJerrycans(int count);

  /// Sealed stock of a product of 1 L or less
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{0 عبوة} =1{عبوة واحدة} =2{عبوتين} few{{count} عبوات} many{{count} عبوة} other{{count} عبوة}}'**
  String stockBottles(int count);

  /// Loose stock in litres
  ///
  /// In ar, this message translates to:
  /// **'{litres} لتر سايب'**
  String stockLoose(String litres);

  /// Sealed stock below zero
  ///
  /// In ar, this message translates to:
  /// **'سالب {stock}'**
  String stockNegative(String stock);

  /// Loose stock below zero
  ///
  /// In ar, this message translates to:
  /// **'سالب {litres} لتر'**
  String stockNegativeLitres(String litres);

  /// Appended to a negative stock line
  ///
  /// In ar, this message translates to:
  /// **'راجع العدّ'**
  String get stockRecount;

  /// Price of a sealed container over 1 L
  ///
  /// In ar, this message translates to:
  /// **'جركن {price}'**
  String priceJerrycan(String price);

  /// Price of a sealed bottle of 1 L or less
  ///
  /// In ar, this message translates to:
  /// **'عبوة {price}'**
  String priceBottle(String price);

  /// Price of one loose litre
  ///
  /// In ar, this message translates to:
  /// **'لتر {price}'**
  String priceLitre(String price);

  /// Title of the collapsed stopped-products card
  ///
  /// In ar, this message translates to:
  /// **'منتجات موقوفة'**
  String get stoppedProducts;

  /// Line under the stopped-products title
  ///
  /// In ar, this message translates to:
  /// **'مخفية من البيع والنقص · تاريخها محفوظ'**
  String get stoppedProductsHint;

  /// When a product was stopped
  ///
  /// In ar, this message translates to:
  /// **'اتوقف {date}'**
  String stoppedOn(String date);

  /// Title of the stop-product confirmation sheet
  ///
  /// In ar, this message translates to:
  /// **'إيقاف المنتج؟'**
  String get stopProductTitle;

  /// What stopping a product does
  ///
  /// In ar, this message translates to:
  /// **'هيتخفى من البيع والنقص، وتاريخه محفوظ.'**
  String get stopProductBody;

  /// Confirms stopping a product
  ///
  /// In ar, this message translates to:
  /// **'إيقاف'**
  String get stopProduct;

  /// Dismisses a sheet without acting
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// Snackbar after stopping a product
  ///
  /// In ar, this message translates to:
  /// **'اتوقف المنتج'**
  String get productStopped;

  /// Snackbar after reactivating a product
  ///
  /// In ar, this message translates to:
  /// **'اتفعّل المنتج'**
  String get productReactivated;

  /// Name field on the new-product screen; optional, but required for used oil
  ///
  /// In ar, this message translates to:
  /// **'اسم المنتج'**
  String get productName;

  /// Hint showing the name used when none is typed
  ///
  /// In ar, this message translates to:
  /// **'تلقائي: {name}'**
  String autoNameHint(String name);

  /// Name hint before brand, grade and size are typed
  ///
  /// In ar, this message translates to:
  /// **'تلقائي من الماركة واللزوجة والحجم'**
  String get autoNameEmpty;

  /// Switch on the new-product screen that makes the product used oil, with no stock and no cost
  ///
  /// In ar, this message translates to:
  /// **'مستعمل (هالك)'**
  String get usedOil;

  /// Hint beside the used-oil switch on the new-product screen
  ///
  /// In ar, this message translates to:
  /// **'زيت أو فلاتر مستعملة: من غير مخزون ولا تكلفة، وسعره كله ربح'**
  String get usedOilHint;

  /// Label of a used product's one price on the new-product and edit screens
  ///
  /// In ar, this message translates to:
  /// **'السعر'**
  String get usedPrice;

  /// Brand field label
  ///
  /// In ar, this message translates to:
  /// **'الماركة'**
  String get brand;

  /// Oil grade (viscosity) field label
  ///
  /// In ar, this message translates to:
  /// **'اللزوجة'**
  String get grade;

  /// Container size field label
  ///
  /// In ar, this message translates to:
  /// **'الحجم'**
  String get size;

  /// Unit shown inside litre fields
  ///
  /// In ar, this message translates to:
  /// **'لتر'**
  String get litreUnit;

  /// Sale mode control label
  ///
  /// In ar, this message translates to:
  /// **'طريقة البيع'**
  String get saleMode;

  /// Sale mode: sold both sealed and by the litre
  ///
  /// In ar, this message translates to:
  /// **'الاتنين'**
  String get saleModeBoth;

  /// Cost of one sealed container, and on the profits screen what the period's sales cost
  ///
  /// In ar, this message translates to:
  /// **'التكلفة'**
  String get cost;

  /// Price of one sealed container
  ///
  /// In ar, this message translates to:
  /// **'سعر الجركن'**
  String get wholePrice;

  /// Price of one loose litre
  ///
  /// In ar, this message translates to:
  /// **'سعر اللتر'**
  String get literPrice;

  /// Sealed containers in stock
  ///
  /// In ar, this message translates to:
  /// **'جراكن مقفولة'**
  String get sealedQty;

  /// Loose litres in stock
  ///
  /// In ar, this message translates to:
  /// **'لتر سايب'**
  String get looseLitres;

  /// Shortage threshold in sealed containers
  ///
  /// In ar, this message translates to:
  /// **'حد النقص'**
  String get minSealed;

  /// Saves the new product
  ///
  /// In ar, this message translates to:
  /// **'حفظ المنتج'**
  String get saveProduct;

  /// Snackbar after saving a new product
  ///
  /// In ar, this message translates to:
  /// **'اتحفظ المنتج'**
  String get productSaved;

  /// Banner title when a stopped product matches the form
  ///
  /// In ar, this message translates to:
  /// **'في منتج موقوف بنفس البيانات'**
  String get matchTitle;

  /// Banner body offering the stopped product
  ///
  /// In ar, this message translates to:
  /// **'{identity} — تفعّله بدل ما تضيف منتج جديد؟'**
  String matchBody(String identity);

  /// Reactivates the matching stopped product
  ///
  /// In ar, this message translates to:
  /// **'تفعيل المنتج'**
  String get reactivateProduct;

  /// Dismisses the match banner
  ///
  /// In ar, this message translates to:
  /// **'لا، منتج جديد'**
  String get notThisOne;

  /// Badge on an invoice paid in cash
  ///
  /// In ar, this message translates to:
  /// **'كاش'**
  String get saleBadgeCash;

  /// Badge on a deferred invoice with nothing paid yet
  ///
  /// In ar, this message translates to:
  /// **'آجل'**
  String get saleBadgeDebt;

  /// Badge on a deferred invoice that is partly paid
  ///
  /// In ar, this message translates to:
  /// **'آجل جزئي'**
  String get saleBadgePartial;

  /// Invoice number and time under the customer's name on the sales tab
  ///
  /// In ar, this message translates to:
  /// **'فاتورة {number} · {time}'**
  String saleSubtitle(int number, String time);

  /// What a partly paid invoice has paid and still owes
  ///
  /// In ar, this message translates to:
  /// **'مدفوع {paid} · باقي {remaining}'**
  String salePaidLine(String paid, String remaining);

  /// How many lines an invoice has
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{0 صنف} =1{صنف واحد} =2{صنفين} few{{count} أصناف} many{{count} صنف} other{{count} صنف}}'**
  String saleLines(int count);

  /// Today, written in place of its date
  ///
  /// In ar, this message translates to:
  /// **'النهارده'**
  String get dayToday;

  /// Yesterday, written in place of its date
  ///
  /// In ar, this message translates to:
  /// **'امبارح'**
  String get dayYesterday;

  /// Tooltip of the day navigator's previous-day button, on the sales tab and the profits screen
  ///
  /// In ar, this message translates to:
  /// **'اليوم اللي قبله'**
  String get previousDay;

  /// Tooltip of the day navigator's next-day button, on the sales tab and the profits screen
  ///
  /// In ar, this message translates to:
  /// **'اليوم اللي بعده'**
  String get nextDay;

  /// Name of an expense saved without a description
  ///
  /// In ar, this message translates to:
  /// **'مصروف'**
  String get expenseUntitled;

  /// Title of the expense sheet when adding one
  ///
  /// In ar, this message translates to:
  /// **'مصروف جديد'**
  String get newExpense;

  /// Title of the expense sheet when editing one
  ///
  /// In ar, this message translates to:
  /// **'تعديل المصروف'**
  String get editExpense;

  /// Subtitle of the expense sheet: the day shown on the sales tab, which the expense is recorded on
  ///
  /// In ar, this message translates to:
  /// **'{date} · بيتسجل على اليوم المعروض'**
  String expenseSheetDay(String date);

  /// Label of a field that takes an amount of money
  ///
  /// In ar, this message translates to:
  /// **'المبلغ'**
  String get amount;

  /// Optional description field of an expense
  ///
  /// In ar, this message translates to:
  /// **'الوصف'**
  String get expenseTitle;

  /// Label over the chips of recent expense descriptions
  ///
  /// In ar, this message translates to:
  /// **'اتكتب قبل كده'**
  String get expenseUsedBefore;

  /// Note under the description: an empty one is saved as «مصروف»
  ///
  /// In ar, this message translates to:
  /// **'لو الوصف فاضي هيتسجل «مصروف»'**
  String get expenseUntitledHint;

  /// Saves a new expense
  ///
  /// In ar, this message translates to:
  /// **'حفظ المصروف'**
  String get saveExpense;

  /// Saves the changes in a sheet opened to edit something
  ///
  /// In ar, this message translates to:
  /// **'حفظ التعديل'**
  String get saveEdit;

  /// Deletes the thing a sheet was opened to edit
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get delete;

  /// Sales tab action that opens the new-expense sheet
  ///
  /// In ar, this message translates to:
  /// **'مصروف'**
  String get expenseAction;

  /// Sales tab action and the new-sale screen title
  ///
  /// In ar, this message translates to:
  /// **'بيع جديد'**
  String get newSale;

  /// 03's subtitle when the sale is saved on a day the sales tab picked, not today
  ///
  /// In ar, this message translates to:
  /// **'بتاريخ {day}'**
  String newSaleOnDay(String day);

  /// Search field hint on the sales tab
  ///
  /// In ar, this message translates to:
  /// **'ابحث باسم العميل أو رقم الفاتورة أو اللوحة'**
  String get salesSearchHint;

  /// Metric: the day's invoiced total
  ///
  /// In ar, this message translates to:
  /// **'إجمالي اليوم'**
  String get dayTotal;

  /// Metric: the day's expenses
  ///
  /// In ar, this message translates to:
  /// **'مصروفات'**
  String get expensesMetric;

  /// Metric: how many of the day's invoices are deferred
  ///
  /// In ar, this message translates to:
  /// **'آجل'**
  String get deferredMetric;

  /// A number of invoices
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{0 فاتورة} =1{فاتورة واحدة} =2{فاتورتين} few{{count} فواتير} many{{count} فاتورة} other{{count} فاتورة}}'**
  String invoiceCount(int count);

  /// Header over the day's invoices, with how many are shown
  ///
  /// In ar, this message translates to:
  /// **'الفواتير · {count}'**
  String invoicesHeader(int count);

  /// Sales tab on a day without invoices
  ///
  /// In ar, this message translates to:
  /// **'مفيش فواتير في اليوم ده'**
  String get noSalesOnDay;

  /// Header over the day's expenses, with how many there are
  ///
  /// In ar, this message translates to:
  /// **'مصروفات اليوم · {count}'**
  String dayExpensesHeader(int count);

  /// Label beside a total amount
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي'**
  String get total;

  /// Snackbar after saving an expense
  ///
  /// In ar, this message translates to:
  /// **'اتسجل المصروف'**
  String get expenseSaved;

  /// Snackbar after deleting an expense
  ///
  /// In ar, this message translates to:
  /// **'اتمسح المصروف'**
  String get expenseDeleted;

  /// Containers over 1 L on a sale line, before «× price»; the digit always stays
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{0 جركن} =1{1 جركن} =2{2 جركن} few{{count} جراكن} many{{count} جركن} other{{count} جركن}}'**
  String saleLineJerrycans(int count);

  /// Bottles of 1 L or less on a sale line, before «× price»; the digit always stays
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{0 عبوة} =1{1 عبوة} =2{2 عبوة} few{{count} عبوات} many{{count} عبوة} other{{count} عبوة}}'**
  String saleLineBottles(int count);

  /// A sale line's quantity times its agreed unit price
  ///
  /// In ar, this message translates to:
  /// **'{quantity} × {price}'**
  String saleLineTimesPrice(String quantity, String price);

  /// Badge on a sale line priced below its list price; the discount per unit
  ///
  /// In ar, this message translates to:
  /// **'خصم {amount}'**
  String saleLineDiscount(String amount);

  /// How a screen reader speaks a struck-through list price
  ///
  /// In ar, this message translates to:
  /// **'كان {price}'**
  String saleLinePriceWas(String price);

  /// Pencil tooltip on a sale line, and the title of the add-item sheet in edit mode
  ///
  /// In ar, this message translates to:
  /// **'تعديل الصنف'**
  String get saleLineEdit;

  /// An amount of oil in litres on the stock-shortage sheet
  ///
  /// In ar, this message translates to:
  /// **'{litres} لتر'**
  String shortageLitres(String litres);

  /// Red note on a sale line the stock does not cover
  ///
  /// In ar, this message translates to:
  /// **'المتاح {available} بس · بعد البيع هيبقى {after}'**
  String shortageNote(String available, String after);

  /// Title of the stock-shortage sheet
  ///
  /// In ar, this message translates to:
  /// **'المخزون مش كفاية'**
  String get shortageTitle;

  /// Shortage sheet tile: the quantity on the line
  ///
  /// In ar, this message translates to:
  /// **'المطلوب'**
  String get shortageRequested;

  /// Shortage sheet tile: the stock left before this line
  ///
  /// In ar, this message translates to:
  /// **'المتاح'**
  String get shortageAvailable;

  /// Shortage sheet tile: the stock this line leaves
  ///
  /// In ar, this message translates to:
  /// **'بعد البيع'**
  String get shortageAfter;

  /// What adding a line beyond the stock does
  ///
  /// In ar, this message translates to:
  /// **'الصنف هيتضاف عادي، وهيظهر في «قرب يخلص» بعلامة «بالسالب» لحد ما تراجع العدّ أو تزوّد المخزون.'**
  String get shortageBody;

  /// Adds the line although the stock does not cover it
  ///
  /// In ar, this message translates to:
  /// **'أضِف برضه'**
  String get shortageAddAnyway;

  /// Goes back to the add-item sheet to change the line
  ///
  /// In ar, this message translates to:
  /// **'عدّل الكمية'**
  String get shortageEditQuantity;

  /// Title of the add-item sheet
  ///
  /// In ar, this message translates to:
  /// **'إضافة صنف'**
  String get saleLineAddTitle;

  /// Label of the item picker on the add-item sheet
  ///
  /// In ar, this message translates to:
  /// **'الصنف'**
  String get saleLineProduct;

  /// Under the item picker: the stock left after the invoice's earlier lines
  ///
  /// In ar, this message translates to:
  /// **'متاح: {stock}'**
  String saleLineAvailable(String stock);

  /// Label of the container-or-litre control on the add-item sheet
  ///
  /// In ar, this message translates to:
  /// **'نوع البيع'**
  String get saleLineUnit;

  /// Segment: sell sealed containers over 1 L
  ///
  /// In ar, this message translates to:
  /// **'جركن'**
  String get saleLineJerrycan;

  /// Segment: sell sealed bottles of 1 L or less
  ///
  /// In ar, this message translates to:
  /// **'عبوة'**
  String get saleLineBottle;

  /// Segment: sell loose litres
  ///
  /// In ar, this message translates to:
  /// **'لتر'**
  String get saleLineLitre;

  /// Label of the quantity stepper on the add-item sheet
  ///
  /// In ar, this message translates to:
  /// **'الكمية'**
  String get saleLineQuantity;

  /// Price field label for a bottle of 1 L or less
  ///
  /// In ar, this message translates to:
  /// **'سعر العبوة'**
  String get saleLineBottlePrice;

  /// Before the struck-through list price when the typed price differs
  ///
  /// In ar, this message translates to:
  /// **'السعر الأساسي'**
  String get saleLineListPrice;

  /// Puts the list price back in the price field
  ///
  /// In ar, this message translates to:
  /// **'رجوع للأساسي'**
  String get saleLineResetPrice;

  /// Badge: the discount on each container over 1 L
  ///
  /// In ar, this message translates to:
  /// **'خصم {amount} على الجركن'**
  String saleLineDiscountJerrycan(String amount);

  /// Badge: the discount on each bottle of 1 L or less
  ///
  /// In ar, this message translates to:
  /// **'خصم {amount} على العبوة'**
  String saleLineDiscountBottle(String amount);

  /// Badge: the discount on each loose litre
  ///
  /// In ar, this message translates to:
  /// **'خصم {amount} على اللتر'**
  String saleLineDiscountLitre(String amount);

  /// The line total above the add-item sheet's button
  ///
  /// In ar, this message translates to:
  /// **'إجمالي الصنف'**
  String get saleLineTotal;

  /// Badge beside the line total: what the discount saves on the whole line
  ///
  /// In ar, this message translates to:
  /// **'وفّر {amount}'**
  String saleLineSaving(String amount);

  /// Adds the line to the invoice
  ///
  /// In ar, this message translates to:
  /// **'إضافة للفاتورة'**
  String get saleLineSubmit;

  /// Customer name field on the new-sale screen
  ///
  /// In ar, this message translates to:
  /// **'اسم العميل'**
  String get newSaleCustomer;

  /// Header over the invoice's lines, with how many there are
  ///
  /// In ar, this message translates to:
  /// **'الأصناف · {count}'**
  String newSaleLinesHeader(int count);

  /// New-sale screen button that opens the add-item sheet
  ///
  /// In ar, this message translates to:
  /// **'إضافة صنف'**
  String get newSaleAddLine;

  /// Error under the lines header when an invoice is saved without lines
  ///
  /// In ar, this message translates to:
  /// **'ضيف صنف واحد على الأقل'**
  String get newSaleNoLines;

  /// Header of the payment card on the new-sale screen
  ///
  /// In ar, this message translates to:
  /// **'طريقة الدفع'**
  String get newSalePayment;

  /// Payment choice: paid in full now
  ///
  /// In ar, this message translates to:
  /// **'كاش'**
  String get newSaleCash;

  /// Payment choice: deferred, all or part paid later
  ///
  /// In ar, this message translates to:
  /// **'آجل'**
  String get newSaleDebt;

  /// Title of the deferred-payment panel
  ///
  /// In ar, this message translates to:
  /// **'بيانات الآجل'**
  String get newSaleDebtDetails;

  /// What the customer pays now on a deferred sale
  ///
  /// In ar, this message translates to:
  /// **'المدفوع دلوقتي'**
  String get newSalePaidNow;

  /// What stays owed on a deferred sale after the amount paid now
  ///
  /// In ar, this message translates to:
  /// **'الباقي آجل'**
  String get newSaleRemaining;

  /// Car plate field on a deferred sale
  ///
  /// In ar, this message translates to:
  /// **'رقم اللوحة'**
  String get newSalePlate;

  /// Label over the pills that fill the plate field with a plate the matched customer used on an earlier sale
  ///
  /// In ar, this message translates to:
  /// **'لوحات العميل اللي فاتت'**
  String get newSaleEarlierPlates;

  /// Customer phone field on a deferred sale
  ///
  /// In ar, this message translates to:
  /// **'رقم التليفون'**
  String get newSalePhone;

  /// Hint showing the shape of an Egyptian mobile number
  ///
  /// In ar, this message translates to:
  /// **'01xxxxxxxxx'**
  String get newSalePhoneHint;

  /// Warning under the deferred-payment fields while the phone is empty
  ///
  /// In ar, this message translates to:
  /// **'من غير تليفون هيبقى صعب تتابع الدين'**
  String get newSaleNoPhone;

  /// Footer line: the invoice at list prices, shown only when there is a discount
  ///
  /// In ar, this message translates to:
  /// **'الأصناف {amount} قبل الخصم'**
  String newSaleListTotal(String amount);

  /// Footer line above the save button: what the discounts save in all
  ///
  /// In ar, this message translates to:
  /// **'وفّر {amount} ج.م'**
  String newSaleSaving(String amount);

  /// Saves the new sale and opens its invoice
  ///
  /// In ar, this message translates to:
  /// **'حفظ وإصدار الفاتورة'**
  String get newSaleSave;

  /// An invoice by its number, without #
  ///
  /// In ar, this message translates to:
  /// **'فاتورة {number}'**
  String invoiceTitle(int number);

  /// Subtitle of the invoice screen: what the preview shows
  ///
  /// In ar, this message translates to:
  /// **'معاينة PDF · A5'**
  String get invoicePreview;

  /// Shares the invoice PDF
  ///
  /// In ar, this message translates to:
  /// **'مشاركة'**
  String get invoiceShare;

  /// Leaves the invoice screen, beside the WhatsApp button
  ///
  /// In ar, this message translates to:
  /// **'تمام'**
  String get invoiceDone;

  /// Label above the invoice number on the printed invoice
  ///
  /// In ar, this message translates to:
  /// **'فاتورة رقم'**
  String get invoiceNumber;

  /// Label above the sale's date on the printed invoice
  ///
  /// In ar, this message translates to:
  /// **'التاريخ'**
  String get invoiceDate;

  /// Label above the customer's name on the printed invoice
  ///
  /// In ar, this message translates to:
  /// **'العميل'**
  String get invoiceCustomer;

  /// Column of the printed invoice's table: the agreed price per unit
  ///
  /// In ar, this message translates to:
  /// **'السعر'**
  String get invoicePrice;

  /// What a deferred invoice has paid so far
  ///
  /// In ar, this message translates to:
  /// **'المدفوع'**
  String get invoicePaid;

  /// Size piece of a line sold by the litre on the printed invoice
  ///
  /// In ar, this message translates to:
  /// **'سايب'**
  String get invoiceLoose;

  /// Thank-you line at the foot of the printed invoice
  ///
  /// In ar, this message translates to:
  /// **'شكرًا لتعاملكم معنا'**
  String get invoiceThanks;

  /// Field error when a payment is more than the customer owes
  ///
  /// In ar, this message translates to:
  /// **'أكبر من المتبقي عليه'**
  String get fieldAboveRemaining;

  /// Debts tab summary: what all the debtors owe together
  ///
  /// In ar, this message translates to:
  /// **'إجمالي الديون'**
  String get debtsTotal;

  /// Debts tab summary: how many customers owe
  ///
  /// In ar, this message translates to:
  /// **'عدد العملاء'**
  String get debtsCustomers;

  /// Search field hint on the debts tab
  ///
  /// In ar, this message translates to:
  /// **'ابحث بالاسم أو التليفون أو اللوحة'**
  String get debtsSearchHint;

  /// Note over the debtors list: the largest debt comes first
  ///
  /// In ar, this message translates to:
  /// **'مرتبين من الأعلى مديونية'**
  String get debtsOrder;

  /// Debts tab when no customer owes anything
  ///
  /// In ar, this message translates to:
  /// **'مفيش ديون'**
  String get debtsEmpty;

  /// Under a debtor's name: the phone and how many invoices are open
  ///
  /// In ar, this message translates to:
  /// **'{phone} · {invoices}'**
  String debtorSubtitle(String phone, String invoices);

  /// Badge on a debtor saved without a phone
  ///
  /// In ar, this message translates to:
  /// **'بدون تليفون'**
  String get noPhone;

  /// Title of the customer statement until the customer's name loads
  ///
  /// In ar, this message translates to:
  /// **'كشف حساب'**
  String get statementTitle;

  /// Tooltip of the statement's button that dials the customer
  ///
  /// In ar, this message translates to:
  /// **'اتصال'**
  String get callCustomer;

  /// The WhatsApp button: the tooltip of 07's app-bar button and the label of 08's footer button
  ///
  /// In ar, this message translates to:
  /// **'واتساب'**
  String get whatsapp;

  /// Caption of the statement PDF sent on WhatsApp, always Arabic: a greeting with the customer's name, the shop, what they owe now
  ///
  /// In ar, this message translates to:
  /// **'أهلًا يا {name}، ده كشف حسابك عند {shop}. المتبقي عليك {amount} ج.م'**
  String whatsappStatement(String name, String shop, String amount);

  /// Caption of the statement PDF sent on WhatsApp when nothing is owed, always Arabic
  ///
  /// In ar, this message translates to:
  /// **'أهلًا يا {name}، ده كشف حسابك عند {shop}. حسابك خالص'**
  String whatsappStatementSettled(String name, String shop);

  /// Caption of a cash invoice's PDF sent on WhatsApp, always Arabic: a greeting, the number, the shop, the total
  ///
  /// In ar, this message translates to:
  /// **'أهلًا يا {name}، دي فاتورتك رقم {number} من {shop}. الإجمالي {total} ج.م'**
  String whatsappInvoice(String name, int number, String shop, String total);

  /// Caption of a آجل invoice's PDF sent on WhatsApp, always Arabic: as for cash, plus what remains
  ///
  /// In ar, this message translates to:
  /// **'أهلًا يا {name}، دي فاتورتك رقم {number} من {shop}. الإجمالي {total} ج.م، والباقي {remaining} ج.م'**
  String whatsappDebtInvoice(
    String name,
    int number,
    String shop,
    String total,
    String remaining,
  );

  /// The bold last line of an invoice caption on WhatsApp for a customer who owes on other invoices, always Arabic: everything they owe today
  ///
  /// In ar, this message translates to:
  /// **'إجمالي حسابك لحد النهارده: {owed} ج.م'**
  String whatsappBalanceLine(String owed);

  /// A line of an invoice's caption on WhatsApp, always Arabic: the day of the engine-oil reminder, when it is today or later
  ///
  /// In ar, this message translates to:
  /// **'معاد تغيير الزيت الجاي يوم {date} تقريبًا، نشوفك بالسلامة'**
  String whatsappNextChange(String date);

  /// A line of an invoice's caption on WhatsApp, always Arabic, after the engine line: the day of the gearbox-oil reminder, when it is today or later
  ///
  /// In ar, this message translates to:
  /// **'معاد تغيير زيت الفتيس الجاي يوم {date} تقريبًا'**
  String whatsappNextGearboxChange(String date);

  /// The statement PDF's closing total of every invoice (always Arabic)
  ///
  /// In ar, this message translates to:
  /// **'إجمالي الفواتير'**
  String get statementTotalInvoices;

  /// The statement PDF's closing total of everything paid (always Arabic)
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المدفوع'**
  String get statementTotalPaid;

  /// The statement PDF's closing total of everything left to pay (always Arabic)
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المتبقي'**
  String get statementTotalRemaining;

  /// Title of 07's sheet that asks what to send on WhatsApp
  ///
  /// In ar, this message translates to:
  /// **'تبعت إيه على واتساب؟'**
  String get whatsappSendTitle;

  /// 07's WhatsApp sheet: a PDF of the invoices still owed, with their lines, what was paid and what remains
  ///
  /// In ar, this message translates to:
  /// **'الفواتير اللي عليه'**
  String get whatsappSendOpen;

  /// 07's WhatsApp sheet row, and the PDF's title and file name, for the invoices still owed on one car
  ///
  /// In ar, this message translates to:
  /// **'فواتير عربية {plate}'**
  String statementPlateTitle(String plate);

  /// 07's first car filter pill: every open invoice, whatever its plate
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get statementAllPlates;

  /// Caption of the one-car PDF sent on WhatsApp, always Arabic: the customer's name, the car's plate, the shop, what is still owed on that car
  ///
  /// In ar, this message translates to:
  /// **'أهلًا يا {name}، دي فواتير عربية {plate} عند {shop}. المتبقي عليها {amount} ج.م'**
  String whatsappStatementPlate(
    String name,
    String plate,
    String shop,
    String amount,
  );

  /// 08's WhatsApp sheet, shown when the customer owes on other invoices too: send the invoice PDF with one more total row, the customer's whole balance. WhatsApp drops a PDF's caption, so the balance goes on the PDF
  ///
  /// In ar, this message translates to:
  /// **'الفاتورة ومعاها إجمالي حسابه ({owed} ج.م)'**
  String whatsappInvoiceWithBalance(String owed);

  /// 08's WhatsApp sheet: send the invoice PDF as previewed
  ///
  /// In ar, this message translates to:
  /// **'الفاتورة بس'**
  String get whatsappInvoiceOnly;

  /// The invoice PDF's last total row when sent with the balance: everything the customer owes today, this invoice and older ones
  ///
  /// In ar, this message translates to:
  /// **'إجمالي حسابك لحد النهارده'**
  String get invoiceAccountTotal;

  /// 07's WhatsApp sheet: a PDF of every invoice, paid-off ones too, and every payment
  ///
  /// In ar, this message translates to:
  /// **'كشف حساب كامل'**
  String get whatsappSendFull;

  /// Statement summary: what the customer still owes
  ///
  /// In ar, this message translates to:
  /// **'المتبقي عليه'**
  String get statementOwes;

  /// Statement summary: how many of the customer's invoices are still open
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{مفيش فواتير مفتوحة} =1{فاتورة واحدة مفتوحة} =2{فاتورتين مفتوحتين} few{{count} فواتير مفتوحة} many{{count} فاتورة مفتوحة} other{{count} فاتورة مفتوحة}}'**
  String openInvoiceCount(int count);

  /// Statement summary: the day of the customer's latest payment
  ///
  /// In ar, this message translates to:
  /// **'آخر دفعة {day}'**
  String lastPayment(String day);

  /// Statement button that opens the payment sheet, and the sheet's title
  ///
  /// In ar, this message translates to:
  /// **'تسجيل دفعة'**
  String get recordPayment;

  /// Caption under the record-payment button: a payment goes to the oldest open invoice first
  ///
  /// In ar, this message translates to:
  /// **'الدفعة بتتوزع تلقائي من الأقدم للأحدث، أو على فاتورة تختارها'**
  String get allocationRule;

  /// Statement section header over the invoices still owed
  ///
  /// In ar, this message translates to:
  /// **'الفواتير المفتوحة'**
  String get openInvoicesHeader;

  /// A deferred invoice's car plate
  ///
  /// In ar, this message translates to:
  /// **'لوحة {plate}'**
  String plateLabel(String plate);

  /// Statement card tile: what the invoice still owes
  ///
  /// In ar, this message translates to:
  /// **'المتبقي'**
  String get invoiceRemaining;

  /// Foot of a statement card: the invoice's latest payment and its day
  ///
  /// In ar, this message translates to:
  /// **'دفعة {amount} ج.م · {day}'**
  String invoiceLatestPayment(String amount, String day);

  /// Foot of a statement card when nothing is paid on the invoice yet
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش دفعات'**
  String get invoiceNoPayments;

  /// Statement section header over the paid-off invoices
  ///
  /// In ar, this message translates to:
  /// **'فواتير خالصة'**
  String get paidOffHeader;

  /// Under a paid-off invoice: its date and its plate
  ///
  /// In ar, this message translates to:
  /// **'{date} · {plate}'**
  String paidOffSubtitle(String date, String plate);

  /// Statement section header over the payment history
  ///
  /// In ar, this message translates to:
  /// **'سجل الدفعات'**
  String get paymentsHeader;

  /// A payment in the history: its amount and its day
  ///
  /// In ar, this message translates to:
  /// **'{amount} ج.م · {day}'**
  String paymentTitle(String amount, String day);

  /// Part of a payment and the invoice it went to, without #
  ///
  /// In ar, this message translates to:
  /// **'{amount} على {number}'**
  String paymentAllocation(String amount, int number);

  /// Under a payment that went to one invoice: that invoice, without #
  ///
  /// In ar, this message translates to:
  /// **'على {number}'**
  String paymentSingleAllocation(int number);

  /// Badge on a deferred invoice that is paid off
  ///
  /// In ar, this message translates to:
  /// **'خالصة'**
  String get saleBadgePaidOff;

  /// Subtitle of the payment sheet: the customer and what they owe
  ///
  /// In ar, this message translates to:
  /// **'{name} · عليه {amount} ج.م'**
  String recordPaymentSubtitle(String name, String amount);

  /// Chip that fills in everything the customer owes
  ///
  /// In ar, this message translates to:
  /// **'كل المتبقي · {amount}'**
  String payAll(String amount);

  /// Header of the payment sheet's preview of how the payment is split
  ///
  /// In ar, this message translates to:
  /// **'التوزيع · الأقدم الأول'**
  String get allocationHeader;

  /// Under an invoice in the payment preview: its day and what it owes before the payment
  ///
  /// In ar, this message translates to:
  /// **'{day} · متبقي {amount}'**
  String allocationSubtitle(String day, String amount);

  /// Badge in the payment preview: the payment pays this invoice off
  ///
  /// In ar, this message translates to:
  /// **'هتتقفل'**
  String get allocationCloses;

  /// Payment preview: what an invoice still owes after the payment
  ///
  /// In ar, this message translates to:
  /// **'يفضل {amount} ج.م'**
  String allocationLeft(String amount);

  /// Payment sheet: what the customer will owe once the payment is saved
  ///
  /// In ar, this message translates to:
  /// **'المتبقي عليه بعد الدفعة'**
  String get owesAfterPayment;

  /// Saves the payment
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الدفعة'**
  String get confirmPayment;

  /// Snackbar after a payment that pays off no invoice
  ///
  /// In ar, this message translates to:
  /// **'اتسجلت دفعة {amount} ج.م'**
  String collectionSaved(String amount);

  /// Snackbar after a payment that pays off one invoice, without #
  ///
  /// In ar, this message translates to:
  /// **'اتسجلت دفعة {amount} ج.م · فاتورة {number} اتقفلت'**
  String collectionSavedClosedOne(String amount, int number);

  /// Snackbar after a payment that pays off two or more invoices, with how many
  ///
  /// In ar, this message translates to:
  /// **'اتسجلت دفعة {amount} ج.م · {count, plural, =0{0 فاتورة اتقفلت} =1{فاتورة واحدة اتقفلت} =2{فاتورتين اتقفلوا} few{{count} فواتير اتقفلت} many{{count} فاتورة اتقفلت} other{{count} فاتورة اتقفلت}}'**
  String collectionSavedClosedMany(String amount, int count);

  /// Home tile label: what all the debtors owe together
  ///
  /// In ar, this message translates to:
  /// **'الديون المستحقة'**
  String get homeDebts;

  /// Caption under the home debts tile: how many customers owe
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{مفيش ديون} =1{على عميل واحد} =2{على عميلين} few{على {count} عملاء} many{على {count} عميل} other{على {count} عميل}}'**
  String homeDebtors(int count);

  /// Home tile label: how many customers bought this month
  ///
  /// In ar, this message translates to:
  /// **'العملاء'**
  String get homeCustomers;

  /// Caption under the home customers tile, and the profits navigator's title for the current month
  ///
  /// In ar, this message translates to:
  /// **'الشهر ده'**
  String get homeThisMonth;

  /// Header of the home card that lists the products running low
  ///
  /// In ar, this message translates to:
  /// **'قرب يخلص'**
  String get lowStockHeader;

  /// Card header button that opens the full list behind the card
  ///
  /// In ar, this message translates to:
  /// **'عرض الكل'**
  String get viewAll;

  /// Badge on a running-low product whose stock is below zero
  ///
  /// In ar, this message translates to:
  /// **'بالسالب'**
  String get lowStockNegative;

  /// Badge on a running-low product: its threshold in sealed containers
  ///
  /// In ar, this message translates to:
  /// **'الحد {threshold}'**
  String lowStockMin(int threshold);

  /// Foot of the running-low card: thresholds count sealed containers, and a negative product needs a recount
  ///
  /// In ar, this message translates to:
  /// **'النقص بالجراكن المقفولة · «بالسالب» = راجع العدّ'**
  String get lowStockFooter;

  /// Home list header over the top three debtors by what they owe; a row opens that customer's statement
  ///
  /// In ar, this message translates to:
  /// **'أكتر ناس عليهم فلوس'**
  String get homeTopDebtors;

  /// Home row title: today's sales so far — the invoice count and the cash/deferred split
  ///
  /// In ar, this message translates to:
  /// **'النهارده لحد دلوقتي'**
  String get homeTodaySoFar;

  /// Home «today so far» line: today's cash total and deferred total, without the currency (placeholders cash «1,200», debt «950»)
  ///
  /// In ar, this message translates to:
  /// **'كاش {cash} · آجل {debt}'**
  String homeCashDebt(String cash, String debt);

  /// Home row title: this calendar month's net profit against all of last month's
  ///
  /// In ar, this message translates to:
  /// **'الشهر ده مقابل اللي فات'**
  String get homeMonthVsLast;

  /// Home «this month vs last» line: last month's net, preformatted, a loss already worded (placeholder net «3,400» or «خسارة 200»)
  ///
  /// In ar, this message translates to:
  /// **'الشهر اللي فات {net}'**
  String homeLastMonth(String net);

  /// Home «this month vs last» delta when this month is ahead, by the amount (placeholder amount «1,200»)
  ///
  /// In ar, this message translates to:
  /// **'أكتر بـ {amount}'**
  String homeMonthUp(String amount);

  /// Home «this month vs last» delta when this month is behind, by the amount, shown without a minus (placeholder amount «1,200»)
  ///
  /// In ar, this message translates to:
  /// **'أقل بـ {amount}'**
  String homeMonthDown(String amount);

  /// Home «this month vs last» delta when the two months' nets are equal
  ///
  /// In ar, this message translates to:
  /// **'زي اللي فات'**
  String get homeMonthSame;

  /// Settings row and sheet title for the shop's name, phone and address
  ///
  /// In ar, this message translates to:
  /// **'بيانات المحل'**
  String get settingsShop;

  /// Under the shop details row: the stored shop name and phone
  ///
  /// In ar, this message translates to:
  /// **'{name} · {phone}'**
  String settingsShopSubtitle(String name, String phone);

  /// Badge on the shop details row: these details print on every invoice
  ///
  /// In ar, this message translates to:
  /// **'على الفاتورة'**
  String get settingsOnInvoice;

  /// Label of the read-only currency row in settings
  ///
  /// In ar, this message translates to:
  /// **'العملة'**
  String get settingsCurrency;

  /// The app's one currency and its symbol, under the currency row
  ///
  /// In ar, this message translates to:
  /// **'جنيه مصري · ج.م'**
  String get settingsCurrencyValue;

  /// Settings row and stepper label: the low-stock threshold a new product starts with
  ///
  /// In ar, this message translates to:
  /// **'حد النقص الافتراضي'**
  String get settingsMinSealed;

  /// Under the default threshold: it seeds new products only and counts sealed containers
  ///
  /// In ar, this message translates to:
  /// **'للمنتجات الجديدة · بالجراكن'**
  String get settingsMinSealedHint;

  /// Shop sheet field: the shop's name, printed on invoices and shown on home
  ///
  /// In ar, this message translates to:
  /// **'اسم المحل'**
  String get shopName;

  /// Shop sheet field: the shop's phone, printed on invoices
  ///
  /// In ar, this message translates to:
  /// **'التليفون'**
  String get shopPhone;

  /// Shop sheet field: the shop's address, printed on invoices
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get shopAddress;

  /// Button that saves a form, such as the shop sheet
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get save;

  /// Snackbar after the shop details are saved
  ///
  /// In ar, this message translates to:
  /// **'اتحفظت بيانات المحل'**
  String get shopSaved;

  /// Settings card title over the five buttons that share the shop's data as Excel files
  ///
  /// In ar, this message translates to:
  /// **'تصدير Excel'**
  String get exportTitle;

  /// Export button for today's stock, and its file name and sheet name, always Arabic in the file
  ///
  /// In ar, this message translates to:
  /// **'المخزون'**
  String get exportStock;

  /// Export button for the products running low, and its file name and sheet name, always Arabic in the file
  ///
  /// In ar, this message translates to:
  /// **'النواقص'**
  String get exportShortages;

  /// Export button for this month's profit and its file name (always Arabic in the file), and the profits screen's title
  ///
  /// In ar, this message translates to:
  /// **'الأرباح'**
  String get exportProfits;

  /// Profit file sheet name (always Arabic in the file) and the profits screen's per-day list header: one row per day with its sales profit, expenses and net
  ///
  /// In ar, this message translates to:
  /// **'ملخص يومي'**
  String get exportDaily;

  /// Profit file sheet name: one row per sale with its cost and price, always Arabic in the file
  ///
  /// In ar, this message translates to:
  /// **'الأرباح بالفاتورة'**
  String get exportProfitByInvoice;

  /// Profit file sheet name and the daily summary's expenses column header (always Arabic in the file), and the profits screen's expenses figure
  ///
  /// In ar, this message translates to:
  /// **'المصروفات'**
  String get exportExpenses;

  /// Daily summary column header (always Arabic in the file) and the profits screen's figure: the sales price minus their cost
  ///
  /// In ar, this message translates to:
  /// **'ربح المبيعات'**
  String get exportSalesProfit;

  /// Daily summary column header (always Arabic in the file) and the profits screen's hero label: sales profit minus expenses
  ///
  /// In ar, this message translates to:
  /// **'الصافي'**
  String get exportNet;

  /// Sales file column header: the time of the sale, always Arabic in the file
  ///
  /// In ar, this message translates to:
  /// **'الوقت'**
  String get exportTime;

  /// Sales and profit files column header: the invoice number, always Arabic in the file
  ///
  /// In ar, this message translates to:
  /// **'فاتورة'**
  String get exportInvoice;

  /// Sales file column header: cash or deferred, always Arabic in the file
  ///
  /// In ar, this message translates to:
  /// **'النوع'**
  String get exportSaleType;

  /// Stock and shortages files column header: sealed containers in stock, always Arabic in the file
  ///
  /// In ar, this message translates to:
  /// **'المقفول'**
  String get exportSealed;

  /// Stock and shortages files column header: the price of one jerrycan or bottle, always Arabic in the file
  ///
  /// In ar, this message translates to:
  /// **'سعر الجركن/العبوة'**
  String get exportUnitPrice;

  /// Profits screen hero label when the period's net is below zero; the amount shows without its sign
  ///
  /// In ar, this message translates to:
  /// **'خسارة'**
  String get profitsLoss;

  /// Home row under the tiles: today's sales profit minus today's expenses; opens the profits screen
  ///
  /// In ar, this message translates to:
  /// **'صافي ربح النهارده'**
  String get homeProfit;

  /// Home row under the tiles when today's net is below zero; the amount shows without its sign
  ///
  /// In ar, this message translates to:
  /// **'خسارة النهارده'**
  String get homeLoss;

  /// Profits screen segment: one calendar day
  ///
  /// In ar, this message translates to:
  /// **'يوم'**
  String get periodDay;

  /// Profits screen segment: one Saturday-to-Friday week
  ///
  /// In ar, this message translates to:
  /// **'أسبوع'**
  String get periodWeek;

  /// Profits screen segment: one calendar month
  ///
  /// In ar, this message translates to:
  /// **'شهر'**
  String get periodMonth;

  /// Profits navigator title for the week that holds today
  ///
  /// In ar, this message translates to:
  /// **'الأسبوع ده'**
  String get thisWeek;

  /// Profits navigator title for an earlier week: the day and month of its Saturday
  ///
  /// In ar, this message translates to:
  /// **'أسبوع {date}'**
  String weekOf(String date);

  /// Profits navigator subtitle: a week's or a month's first and last day
  ///
  /// In ar, this message translates to:
  /// **'{from} – {to}'**
  String periodRange(String from, String to);

  /// Tooltip of the profits navigator's previous-week button
  ///
  /// In ar, this message translates to:
  /// **'الأسبوع اللي قبله'**
  String get previousWeek;

  /// Tooltip of the profits navigator's next-week button
  ///
  /// In ar, this message translates to:
  /// **'الأسبوع اللي بعده'**
  String get nextWeek;

  /// Tooltip of the profits navigator's previous-month button
  ///
  /// In ar, this message translates to:
  /// **'الشهر اللي قبله'**
  String get previousMonth;

  /// Tooltip of the profits navigator's next-month button
  ///
  /// In ar, this message translates to:
  /// **'الشهر اللي بعده'**
  String get nextMonth;

  /// A day's row in the profits screen's daily summary: its sales profit and its expenses, without the currency
  ///
  /// In ar, this message translates to:
  /// **'ربح المبيعات {profit} · المصروفات {expenses}'**
  String profitsDayLine(String profit, String expenses);

  /// Title of the settings card that backs the shop's data up to Google Drive
  ///
  /// In ar, this message translates to:
  /// **'النسخ الاحتياطي · Google Drive'**
  String get backupTitle;

  /// Backup card status line: when the last backup was made
  ///
  /// In ar, this message translates to:
  /// **'آخر نسخة: {when}'**
  String backupLast(String when);

  /// A backup's day and its time: today, yesterday or the date, then the time
  ///
  /// In ar, this message translates to:
  /// **'{day} {time}'**
  String backupDayTime(String day, String time);

  /// Backup card status line before the first backup
  ///
  /// In ar, this message translates to:
  /// **'لسه ما اتعملتش نسخة'**
  String get backupNever;

  /// Backup card status line while a backup runs
  ///
  /// In ar, this message translates to:
  /// **'بيتنسخ دلوقتي…'**
  String get backupRunning;

  /// Backup card status line while a copy is restored
  ///
  /// In ar, this message translates to:
  /// **'بيسترجع النسخة…'**
  String get backupRestoring;

  /// Backup card status line when a backup waits for the internet
  ///
  /// In ar, this message translates to:
  /// **'هيتنسخ أول ما النت يرجع'**
  String get backupWaiting;

  /// Backup card status line when the last backup attempt failed
  ///
  /// In ar, this message translates to:
  /// **'آخر محاولة نسخ ما نجحتش'**
  String get backupFailedLine;

  /// Footnote of the backup card: Drive keeps the newest three copies, and a backup retries by itself once the internet is back
  ///
  /// In ar, this message translates to:
  /// **'بيحتفظ بآخر 3 نسخ · بيكمل لوحده أول ما النت يرجع'**
  String get backupNote;

  /// Button that backs the shop's data up to Google Drive now
  ///
  /// In ar, this message translates to:
  /// **'نسخ دلوقتي'**
  String get backupNow;

  /// Button that restores a copy from Google Drive, on the backup card and its sheets
  ///
  /// In ar, this message translates to:
  /// **'استرجاع نسخة'**
  String get backupRestore;

  /// Snackbar after a backup
  ///
  /// In ar, this message translates to:
  /// **'اتعملت نسخة احتياطية'**
  String get backupDone;

  /// Snackbar after a copy is restored
  ///
  /// In ar, this message translates to:
  /// **'اترجعت النسخة'**
  String get backupRestored;

  /// Title of the sheet listing the copies on Google Drive
  ///
  /// In ar, this message translates to:
  /// **'اختار نسخة'**
  String get backupChoose;

  /// Error when the Google account holds no copy to restore
  ///
  /// In ar, this message translates to:
  /// **'مفيش نسخ على حساب جوجل ده'**
  String get backupNoCopies;

  /// Title of the sheet that confirms restoring a copy
  ///
  /// In ar, this message translates to:
  /// **'ترجّع النسخة دي؟'**
  String get restoreConfirmTitle;

  /// What restoring a copy does to this phone's data
  ///
  /// In ar, this message translates to:
  /// **'كل بيانات المحل اللي على الموبايل ده هتتمسح وتتبدّل ببيانات النسخة دي.'**
  String get restoreConfirmBody;

  /// Warning on the restore confirmation when this phone has changes no copy holds yet
  ///
  /// In ar, this message translates to:
  /// **'في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.'**
  String get restorePendingWarning;

  /// Title of the sheet a phone's first backup shows when the Google account already holds copies
  ///
  /// In ar, this message translates to:
  /// **'في نسخ على الحساب ده'**
  String get backupFoundTitle;

  /// Body of that sheet: when the newest copy was made, and what backing this phone up does to the old copies
  ///
  /// In ar, this message translates to:
  /// **'آخر نسخة: {when}. لو نسخت الموبايل ده، نسخه هتاخد مكان القديمة.'**
  String backupFoundBody(String when);

  /// Button on that sheet that backs this phone up anyway
  ///
  /// In ar, this message translates to:
  /// **'نسخ الموبايل ده'**
  String get backupThisPhone;

  /// Pill on the home hero: when the last backup was made, its time today or its day otherwise
  ///
  /// In ar, this message translates to:
  /// **'آخر نسخة {when}'**
  String backupPill(String when);

  /// Pill on the home hero while no Google account is linked for backups; a tap opens the settings tab's backup card
  ///
  /// In ar, this message translates to:
  /// **'فعّل النسخ'**
  String get backupPillOff;

  /// Pill on the home hero when the last backup attempt failed; a tap opens the settings tab's backup card
  ///
  /// In ar, this message translates to:
  /// **'النسخ واقف'**
  String get backupPillFailed;

  /// Pill on the home hero while saved changes wait for the next automatic backup
  ///
  /// In ar, this message translates to:
  /// **'في انتظار النسخ'**
  String get backupPillWaiting;

  /// Pill on the home hero while a backup uploads
  ///
  /// In ar, this message translates to:
  /// **'بيتنسخ…'**
  String get backupPillRunning;

  /// Backup card line under the status while saved changes wait for the next backup
  ///
  /// In ar, this message translates to:
  /// **'في تغييرات لسه ما اتنسختش'**
  String get backupUnsaved;

  /// Error when there is no internet connection or a request took too long
  ///
  /// In ar, this message translates to:
  /// **'مفيش نت، اتأكد من الاتصال وحاول تاني'**
  String get networkError;

  /// Error when the Google account could not be reached or refused access to Drive
  ///
  /// In ar, this message translates to:
  /// **'ما قدرناش نوصل لحساب جوجل، حاول تاني'**
  String get googleAccountError;

  /// Error when a copy was made by another version of the app
  ///
  /// In ar, this message translates to:
  /// **'النسخة دي معمولة بإصدار تاني من البرنامج'**
  String get backupIncompatible;

  /// Error when a downloaded copy is not a valid backup
  ///
  /// In ar, this message translates to:
  /// **'الملف ده مش نسخة سليمة'**
  String get backupInvalid;

  /// Label of the optional barcode field on the new product screen
  ///
  /// In ar, this message translates to:
  /// **'الباركود'**
  String get barcode;

  /// Tooltip of the scan buttons on the new product screen and the add-item sheet, and the barcode scanner's title
  ///
  /// In ar, this message translates to:
  /// **'امسح الباركود'**
  String get scanBarcode;

  /// Tooltip of the button at the end of the phone fields on the new sale screen and the shop sheet; it opens the phone's contacts and takes the picked contact's number
  ///
  /// In ar, this message translates to:
  /// **'اختار من جهات الاتصال'**
  String get pickContact;

  /// Subtitle of the barcode scanner
  ///
  /// In ar, this message translates to:
  /// **'وجّه الكاميرا على الباركود'**
  String get scanHint;

  /// Tooltip of the scanner's flash button while the flash is off
  ///
  /// In ar, this message translates to:
  /// **'شغّل الفلاش'**
  String get torchOn;

  /// Tooltip of the scanner's flash button while the flash is on
  ///
  /// In ar, this message translates to:
  /// **'اقفل الفلاش'**
  String get torchOff;

  /// Title the scanner shows when the camera permission is refused
  ///
  /// In ar, this message translates to:
  /// **'مفيش إذن للكاميرا'**
  String get cameraDenied;

  /// What to do when the camera permission is refused
  ///
  /// In ar, this message translates to:
  /// **'اسمح للبرنامج يستخدم الكاميرا من إعدادات الموبايل، أو اكتب الباركود بإيدك'**
  String get cameraDeniedBody;

  /// Title the scanner shows when the phone has no camera or it fails to start
  ///
  /// In ar, this message translates to:
  /// **'الكاميرا مش شغالة'**
  String get cameraUnavailable;

  /// Button that closes the scanner so the barcode can be typed
  ///
  /// In ar, this message translates to:
  /// **'اكتبه بإيدك'**
  String get scanTypeInstead;

  /// Field error on the new product screen when another product already has this barcode
  ///
  /// In ar, this message translates to:
  /// **'الباركود ده على منتج تاني'**
  String get fieldBarcodeTaken;

  /// Field error under the add-item picker when no product has the scanned barcode
  ///
  /// In ar, this message translates to:
  /// **'مفيش منتج بالباركود ده'**
  String get fieldUnknownBarcode;

  /// Field error on the restock screen when no quantity was added
  ///
  /// In ar, this message translates to:
  /// **'زوّد كمية أول'**
  String get fieldAddedRequired;

  /// Title of the restock screen and the restock action in the product actions sheet
  ///
  /// In ar, this message translates to:
  /// **'توريد'**
  String get restock;

  /// Primary button that saves a restock
  ///
  /// In ar, this message translates to:
  /// **'زوّد المخزون'**
  String get restockConfirm;

  /// Success message after a restock
  ///
  /// In ar, this message translates to:
  /// **'المخزون اتزوّد'**
  String get restockSaved;

  /// Section header over the added-quantity fields on the restock screen
  ///
  /// In ar, this message translates to:
  /// **'الكمية اللي جت'**
  String get restockArrived;

  /// Label of the added sealed-quantity field on the restock screen
  ///
  /// In ar, this message translates to:
  /// **'الكمية المضافة'**
  String get addedSealed;

  /// Label of the new-cost field on the restock screen
  ///
  /// In ar, this message translates to:
  /// **'سعر التوريد'**
  String get restockCostField;

  /// Helper under the restock cost field, explaining it replaces the cost
  ///
  /// In ar, this message translates to:
  /// **'ده بيبقى آخر سعر للتكلفة'**
  String get restockCostHelper;

  /// Section header over the after-restock stock preview
  ///
  /// In ar, this message translates to:
  /// **'بعد التوريد'**
  String get afterRestock;

  /// Error title when the restock screen opens on a missing or used-oil product
  ///
  /// In ar, this message translates to:
  /// **'المنتج ده مش موجود'**
  String get restockNotFound;

  /// Title of the edit-product screen
  ///
  /// In ar, this message translates to:
  /// **'تعديل المنتج'**
  String get editProductTitle;

  /// Primary button that saves product edits
  ///
  /// In ar, this message translates to:
  /// **'حفظ التعديلات'**
  String get saveChanges;

  /// Success message after saving product edits
  ///
  /// In ar, this message translates to:
  /// **'اتحفظت التعديلات'**
  String get changesSaved;

  /// Callout title on the edit screen for a stopped product
  ///
  /// In ar, this message translates to:
  /// **'المنتج ده موقوف'**
  String get editStoppedTitle;

  /// Callout body on the edit screen for a stopped product
  ///
  /// In ar, this message translates to:
  /// **'مخفي من البيع والنقص — فعّله تاني علشان يرجع.'**
  String get editStoppedBody;

  /// Caption under the locked size/sale-mode fields on the edit screen
  ///
  /// In ar, this message translates to:
  /// **'مش بيتغير — مربوط بفواتير قديمة'**
  String get lockedByHistory;

  /// Hint on the read-only stock row of the edit screen
  ///
  /// In ar, this message translates to:
  /// **'المخزون بيتعدّل من توريد أو جرد'**
  String get stockEditHint;

  /// Field error when edited brand/grade/size match another product
  ///
  /// In ar, this message translates to:
  /// **'فيه منتج بنفس الماركة واللزوجة والحجم'**
  String get fieldDuplicateProduct;

  /// Title of the recount screen
  ///
  /// In ar, this message translates to:
  /// **'جرد المخزون'**
  String get recountTitle;

  /// Section header over the counted-stock fields
  ///
  /// In ar, this message translates to:
  /// **'العدد الفعلي'**
  String get recountActual;

  /// Helper explaining what to do on the recount screen
  ///
  /// In ar, this message translates to:
  /// **'عُدّ اللي على الرف دلوقتي واكتب العدد الصح — ده هيصلّح المخزون المسجّل'**
  String get recountHelp;

  /// Label of the current-stock line in the recount preview
  ///
  /// In ar, this message translates to:
  /// **'دلوقتي'**
  String get recountCurrent;

  /// Label of the after-recount line in the preview
  ///
  /// In ar, this message translates to:
  /// **'بعد الجرد'**
  String get afterRecount;

  /// Shown when the counted stock equals the recorded stock
  ///
  /// In ar, this message translates to:
  /// **'العدد زي المسجّل — مفيش حاجة هتتغير'**
  String get recountNoChange;

  /// Primary button that saves a recount
  ///
  /// In ar, this message translates to:
  /// **'حفظ الجرد'**
  String get recountSave;

  /// Success message after a recount
  ///
  /// In ar, this message translates to:
  /// **'اتظبط المخزون'**
  String get recountSaved;

  /// Title of the large-delta recount confirmation sheet
  ///
  /// In ar, this message translates to:
  /// **'الفرق كبير شوية'**
  String get recountConfirmTitle;

  /// Body of the large-delta recount confirmation
  ///
  /// In ar, this message translates to:
  /// **'المسجّل {from} والفعلي {to} — تأكد إنك عدّيت صح قبل ما تحفظ'**
  String recountConfirmBody(String from, String to);

  /// Secondary button on the large-delta recount sheet
  ///
  /// In ar, this message translates to:
  /// **'راجع تاني'**
  String get recountConfirmReview;

  /// Tooltip of the actions (⋮) button on a product row
  ///
  /// In ar, this message translates to:
  /// **'إجراءات المنتج'**
  String get productActions;

  /// Title of the void-sale confirmation sheet
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الفاتورة'**
  String get voidSaleTitle;

  /// Primary danger button that voids a sale
  ///
  /// In ar, this message translates to:
  /// **'ألغِ الفاتورة'**
  String get voidSaleConfirm;

  /// Secondary button that dismisses the void-sale sheet
  ///
  /// In ar, this message translates to:
  /// **'سيبها'**
  String get voidSaleKeep;

  /// Success message after a sale is voided
  ///
  /// In ar, this message translates to:
  /// **'اتلغت الفاتورة'**
  String get saleVoided;

  /// Badge on a voided sale row and invoice
  ///
  /// In ar, this message translates to:
  /// **'ملغاة'**
  String get voidedBadge;

  /// Title of the void-collection confirmation sheet
  ///
  /// In ar, this message translates to:
  /// **'إلغاء التحصيل'**
  String get collectionVoidTitle;

  /// Primary danger button that voids a collection
  ///
  /// In ar, this message translates to:
  /// **'ألغِ التحصيل'**
  String get collectionVoidConfirm;

  /// Label of the balance after voiding a collection
  ///
  /// In ar, this message translates to:
  /// **'المتبقي عليه بعد الإلغاء'**
  String get owesAfterVoid;

  /// Header over the invoices a voided collection re-opens or grows
  ///
  /// In ar, this message translates to:
  /// **'الفواتير اللي كان عليها التحصيل ده'**
  String get reopenHeader;

  /// Badge on a paid-off invoice that re-opens when its collection is voided
  ///
  /// In ar, this message translates to:
  /// **'هتتفتح تاني'**
  String get invoiceReopens;

  /// Label on a still-open invoice that grows when its collection is voided
  ///
  /// In ar, this message translates to:
  /// **'يبقى عليها {amount} ج.م'**
  String invoiceKeepsOwing(String amount);

  /// Success message after a collection is voided
  ///
  /// In ar, this message translates to:
  /// **'اتلغى التحصيل'**
  String get collectionVoided;

  /// Collection sheet mode: allocate oldest invoice first (default)
  ///
  /// In ar, this message translates to:
  /// **'الأقدم الأول'**
  String get oldestFirstMode;

  /// Collection sheet mode: direct the whole amount to one chosen invoice
  ///
  /// In ar, this message translates to:
  /// **'اختار فاتورة'**
  String get chooseInvoiceMode;

  /// Shows which invoice a directed collection targets
  ///
  /// In ar, this message translates to:
  /// **'على فاتورة {number}'**
  String onInvoice(int number);

  /// Failure when a directed collection targets a closed invoice or exceeds its remaining
  ///
  /// In ar, this message translates to:
  /// **'الفاتورة دي مش مفتوحة للمبلغ ده'**
  String get invoiceClosed;

  /// On the void-sale sheet: the other invoices a voided collection had paid, which re-open (D1)
  ///
  /// In ar, this message translates to:
  /// **'وهترجع عليها فلوس تاني: {invoices}'**
  String voidSaleReopens(String invoices);

  /// Header of the payment preview when the owner chose one invoice
  ///
  /// In ar, this message translates to:
  /// **'التوزيع · على الفاتورة المختارة'**
  String get directedAllocationHeader;

  /// Field error: a directed collection is more than the chosen invoice still owes
  ///
  /// In ar, this message translates to:
  /// **'أكبر من المتبقي على الفاتورة دي'**
  String get fieldAboveInvoiceRemaining;

  /// Void-sale sheet: the sale's stock lines go back into stock
  ///
  /// In ar, this message translates to:
  /// **'الكميات هترجع للمخزون.'**
  String get voidSaleStock;

  /// Void-sale sheet: the sale has only used-oil lines, so no stock moves
  ///
  /// In ar, this message translates to:
  /// **'المخزون مش هيتأثر.'**
  String get voidSaleNoStock;

  /// Void-sale sheet: the down-payment taken at the sale is voided with it
  ///
  /// In ar, this message translates to:
  /// **'المقدّم اللي اتدفع وقت البيع هيتلغي.'**
  String get voidSaleDownPayment;

  /// Void-sale sheet: a collection that paid this invoice is voided with it (D1)
  ///
  /// In ar, this message translates to:
  /// **'التحصيل اللي اتدفع عليها هيتلغي.'**
  String get voidSaleCollections;

  /// Void-sale sheet: the voided invoice stays listed, marked
  ///
  /// In ar, this message translates to:
  /// **'الفاتورة هتفضل في المبيعات مكتوب عليها ملغاة.'**
  String get voidSaleMarked;

  /// Escape button on a destructive confirm whose action is itself «إلغاء…»
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get goBack;

  /// Hint on a down-payment row in 07's history: it can only be voided with its sale
  ///
  /// In ar, this message translates to:
  /// **'المقدّم بيتلغي مع الفاتورة'**
  String get downPaymentNoVoidHint;

  /// Switch on the new-product screen that makes the product one general type, such as a filter, counted and sold by the piece
  ///
  /// In ar, this message translates to:
  /// **'بيتباع بالقطعة'**
  String get byPiece;

  /// Hint beside the by-the-piece switch on the new-product screen
  ///
  /// In ar, this message translates to:
  /// **'زي الفلاتر: اسم عام بسعر وتكلفة متوسطين'**
  String get byPieceHint;

  /// Line under a by-the-piece product's name on the products tab, in place of brand, grade and size
  ///
  /// In ar, this message translates to:
  /// **'سعر وتكلفة متوسطين'**
  String get pieceIdentity;

  /// Badge on a by-the-piece product's row on the products tab
  ///
  /// In ar, this message translates to:
  /// **'بالقطعة'**
  String get saleModePiece;

  /// Cost field of a by-the-piece product: the average cost of one piece
  ///
  /// In ar, this message translates to:
  /// **'متوسط التكلفة'**
  String get averageCost;

  /// Price field of a by-the-piece product: the average price of one piece
  ///
  /// In ar, this message translates to:
  /// **'متوسط السعر'**
  String get averagePrice;

  /// Stock field of a by-the-piece product: how many pieces there are
  ///
  /// In ar, this message translates to:
  /// **'العدد'**
  String get pieceCount;

  /// Price field label on the add-item sheet for a by-the-piece product
  ///
  /// In ar, this message translates to:
  /// **'سعر القطعة'**
  String get piecePrice;

  /// Segment: sell a by-the-piece product by the piece
  ///
  /// In ar, this message translates to:
  /// **'قطعة'**
  String get saleLinePiece;

  /// Price of one piece on the products tab
  ///
  /// In ar, this message translates to:
  /// **'القطعة {price}'**
  String pricePiece(String price);

  /// Discount per piece on the add-item sheet
  ///
  /// In ar, this message translates to:
  /// **'خصم {amount} على القطعة'**
  String saleLineDiscountPiece(String amount);

  /// Stock of a by-the-piece product
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{0 قطعة} =1{قطعة واحدة} =2{قطعتين} few{{count} قطع} many{{count} قطعة} other{{count} قطعة}}'**
  String stockPieces(int count);

  /// Pieces on a sale line, before «× price»; the digit always stays
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{0 قطعة} =1{1 قطعة} =2{2 قطعة} few{{count} قطع} many{{count} قطعة} other{{count} قطعة}}'**
  String saleLinePieces(int count);

  /// Field error when a by-the-piece product's name matches another by-the-piece product, active or stopped
  ///
  /// In ar, this message translates to:
  /// **'فيه صنف بنفس الاسم'**
  String get fieldDuplicateName;

  /// Field error when a container's cost is above its jerrycan price or the same container sold by the litre: under the cost on new product and restock, under the price on edit product
  ///
  /// In ar, this message translates to:
  /// **'التكلفة أعلى من سعر البيع'**
  String get fieldCostAbovePrice;

  /// Field error on the add-item sheet when the agreed price of a unit is below its cost
  ///
  /// In ar, this message translates to:
  /// **'السعر أقل من التكلفة'**
  String get fieldPriceBelowCost;

  /// Field error on the add-item sheet naming the unit's cost the agreed price went below
  ///
  /// In ar, this message translates to:
  /// **'السعر أقل من التكلفة — التكلفة {cost} ج.م'**
  String fieldPriceBelowCostOf(String cost);

  /// Field error on the new-supplier sheet when the name matches another supplier's, folded
  ///
  /// In ar, this message translates to:
  /// **'فيه مورد بالاسم ده'**
  String get fieldDuplicateSupplier;

  /// Field error on the new supplier invoice sheet when the amount paid now is above the invoice total
  ///
  /// In ar, this message translates to:
  /// **'أكبر من إجمالي الفاتورة'**
  String get fieldAboveTotal;

  /// Field error on the supplier payment sheet when the amount is above what the shop owes the supplier
  ///
  /// In ar, this message translates to:
  /// **'أكبر من اللي علينا'**
  String get fieldAboveOwed;

  /// Marks a debt recorded without items, owed from before the app: 07's card badge, the invoice and statement PDFs, and 06's button
  ///
  /// In ar, this message translates to:
  /// **'مديونية قديمة'**
  String get openingDebt;

  /// Title of the screen that records an old debt
  ///
  /// In ar, this message translates to:
  /// **'تسجيل مديونية قديمة'**
  String get openingDebtTitle;

  /// The old debt's date field
  ///
  /// In ar, this message translates to:
  /// **'تاريخ المديونية'**
  String get openingDebtSince;

  /// Caption under the old debt form explaining where it lands
  ///
  /// In ar, this message translates to:
  /// **'بتتسجل على العميل في صفحة الديون، ومش بتتحسب في المبيعات ولا الأرباح'**
  String get openingDebtHint;

  /// Snackbar after an old debt is saved
  ///
  /// In ar, this message translates to:
  /// **'اتسجلت المديونية'**
  String get openingDebtSaved;

  /// Void sheet's last sentence for an old debt, which never shows on the sales tab
  ///
  /// In ar, this message translates to:
  /// **'المديونية هتتشال من حساب العميل، ومش بتظهر في المبيعات.'**
  String get voidOpeningDebt;

  /// Action on a snackbar that takes the last change back
  ///
  /// In ar, this message translates to:
  /// **'تراجع'**
  String get undo;

  /// First oil-change reminder sent on WhatsApp, always Arabic, for a car with a plate
  ///
  /// In ar, this message translates to:
  /// **'أهلًا يا {name}، معاك {shop}. آخر مرة غيّرنا زيت عربية {plate} كانت يوم {date}، ومعاد التغيير الجاي قرّب تقريبًا. تنوّرنا في أي وقت.'**
  String reminderMessageFirst(
    String name,
    String shop,
    String plate,
    String date,
  );

  /// First oil-change reminder sent on WhatsApp, always Arabic, for a car with no plate
  ///
  /// In ar, this message translates to:
  /// **'أهلًا يا {name}، معاك {shop}. آخر مرة غيّرنا زيت عربيتك كانت يوم {date}، ومعاد التغيير الجاي قرّب تقريبًا. تنوّرنا في أي وقت.'**
  String reminderMessageFirstNoPlate(String name, String shop, String date);

  /// Gearbox-oil reminder sent on WhatsApp, always Arabic, for a car with a plate
  ///
  /// In ar, this message translates to:
  /// **'أهلًا يا {name}، معاك {shop}. آخر مرة غيّرنا زيت فتيس عربية {plate} كانت يوم {date}، ومعاد تغيير زيت الفتيس الجاي قرّب تقريبًا. تنوّرنا في أي وقت.'**
  String reminderMessageGearbox(
    String name,
    String shop,
    String plate,
    String date,
  );

  /// Gearbox-oil reminder sent on WhatsApp, always Arabic, for a car with no plate
  ///
  /// In ar, this message translates to:
  /// **'أهلًا يا {name}، معاك {shop}. آخر مرة غيّرنا زيت فتيس عربيتك كانت يوم {date}، ومعاد تغيير زيت الفتيس الجاي قرّب تقريبًا. تنوّرنا في أي وقت.'**
  String reminderMessageGearboxNoPlate(String name, String shop, String date);

  /// First word of a gearbox-oil reminder's subtitle on the reminders list and home's card
  ///
  /// In ar, this message translates to:
  /// **'فتيس'**
  String get reminderGearboxTag;

  /// In a reminder's subtitle, in place of an invoice number, for a reminder added with no sale
  ///
  /// In ar, this message translates to:
  /// **'زيت العميل'**
  String get reminderOwnOil;

  /// 03's switch row, shown when the lines make an oil change: set a reminder for the next one
  ///
  /// In ar, this message translates to:
  /// **'فكّرني بتغيير الزيت'**
  String get reminderSwitch;

  /// 03's second switch row, shown when the lines make a gearbox-oil change: set a reminder for the next one
  ///
  /// In ar, this message translates to:
  /// **'فكّرني بتغيير زيت الفتيس'**
  String get reminderSwitchGearbox;

  /// Reminder choice: two weeks after the sale
  ///
  /// In ar, this message translates to:
  /// **'أسبوعين'**
  String get reminderSpanTwoWeeks;

  /// Reminder choice: that many months after the sale (1, 2, 3, 4 or 6)
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{0 شهر} =1{شهر} =2{شهرين} few{{count} شهور} many{{count} شهر} other{{count} شهر}}'**
  String reminderSpanMonths(int count);

  /// Reminder choice: a year after the sale, the last day the calendar allows
  ///
  /// In ar, this message translates to:
  /// **'سنة'**
  String get reminderSpanYear;

  /// Reminder button that opens the calendar, before a day is picked
  ///
  /// In ar, this message translates to:
  /// **'اختار يوم'**
  String get reminderPickDay;

  /// Line under the reminder choices: the day the next oil change is estimated
  ///
  /// In ar, this message translates to:
  /// **'معاد التغيير الجاي: يوم {date} تقريبًا'**
  String reminderDueLine(String date);

  /// 08's engine-oil reminder row title; the day sits under it (reminderDueDay)
  ///
  /// In ar, this message translates to:
  /// **'معاد التغيير الجاي'**
  String get reminderNextTitle;

  /// 08's gearbox-oil reminder row title; the day sits under it (reminderDueDay)
  ///
  /// In ar, this message translates to:
  /// **'معاد تغيير الفتيس الجاي'**
  String get reminderNextTitleGearbox;

  /// 08's reminder row subtitle: the day the next oil change is estimated
  ///
  /// In ar, this message translates to:
  /// **'يوم {date} تقريبًا'**
  String reminderDueDay(String date);

  /// Warning under a reminder's phone field (03, 08's sheet) while the phone is empty
  ///
  /// In ar, this message translates to:
  /// **'من غير رقم مش هنقدر نبعتله تذكير'**
  String get reminderNoPhone;

  /// 08's reminder row subtitle for a kind that has no reminder; the title says which kind
  ///
  /// In ar, this message translates to:
  /// **'من غير تذكير'**
  String get reminderNone;

  /// 08's button that opens the reminder sheet for an invoice with no reminder
  ///
  /// In ar, this message translates to:
  /// **'ضيف تذكير'**
  String get reminderAdd;

  /// 08's button that opens the reminder sheet for an invoice that has a reminder
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get reminderEdit;

  /// Neutral badge on 08's reminder row once the reminder was sent on WhatsApp
  ///
  /// In ar, this message translates to:
  /// **'اتبعت'**
  String get reminderSent;

  /// The reminder sheet's save button
  ///
  /// In ar, this message translates to:
  /// **'حفظ'**
  String get reminderSave;

  /// The reminder sheet's title for an engine-oil reminder
  ///
  /// In ar, this message translates to:
  /// **'تذكير تغيير الزيت'**
  String get reminderSheetTitle;

  /// The reminder sheet's title for a gearbox-oil reminder
  ///
  /// In ar, this message translates to:
  /// **'تذكير تغيير زيت الفتيس'**
  String get reminderSheetTitleGearbox;

  /// Title of the oil-change reminders list and of home's card
  ///
  /// In ar, this message translates to:
  /// **'معادهم للتغيير'**
  String get remindersTitle;

  /// Header of the reminders list's rows whose customer has no phone number
  ///
  /// In ar, this message translates to:
  /// **'من غير رقم'**
  String get remindersNoPhone;

  /// Badge on a reminder row sent on WhatsApp in the last week, and the title of the list's section of them
  ///
  /// In ar, this message translates to:
  /// **'تم التنبيه'**
  String get reminderNotified;

  /// Empty state of the reminders list
  ///
  /// In ar, this message translates to:
  /// **'محدش معاده دلوقتي'**
  String get remindersEmpty;

  /// Under the empty state of the reminders list
  ///
  /// In ar, this message translates to:
  /// **'لما يقرّب معاد حد هيظهر هنا'**
  String get remindersEmptyHint;

  /// Button on a reminder row whose customer has no phone: opens the reminder sheet to add the number
  ///
  /// In ar, this message translates to:
  /// **'زوّد رقمه'**
  String get reminderAddPhone;

  /// Option in a reminder row's menu: opens the reminder sheet to change the date
  ///
  /// In ar, this message translates to:
  /// **'غيّر المعاد'**
  String get reminderChange;

  /// Option in a reminder row's menu: deletes the reminder
  ///
  /// In ar, this message translates to:
  /// **'شيل'**
  String get reminderRemove;

  /// Badge on a reminder row whose day is today
  ///
  /// In ar, this message translates to:
  /// **'المعاد النهارده'**
  String get reminderDueToday;

  /// Badge on a reminder row whose day is tomorrow
  ///
  /// In ar, this message translates to:
  /// **'المعاد بكره'**
  String get reminderDueTomorrow;

  /// Badge on a reminder row whose day is still ahead, in days
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{المعاد النهارده} =1{المعاد بعد يوم} =2{المعاد بعد يومين} few{المعاد بعد {count} أيام} many{المعاد بعد {count} يوم} other{المعاد بعد {count} يوم}}'**
  String reminderDueIn(int count);

  /// Badge on a reminder row whose day has passed, in days
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{المعاد النهارده} =1{المعاد عدّى من يوم} =2{المعاد عدّى من يومين} few{المعاد عدّى من {count} أيام} many{المعاد عدّى من {count} يوم} other{المعاد عدّى من {count} يوم}}'**
  String reminderOverdue(int count);

  /// Snackbar after WhatsApp opened for a reminder, with an undo
  ///
  /// In ar, this message translates to:
  /// **'فتحنا واتساب لـ {name}'**
  String reminderOpened(String name);

  /// Snackbar after a reminder was deleted, with an undo
  ///
  /// In ar, this message translates to:
  /// **'شلنا تذكير {name}'**
  String reminderRemoved(String name);

  /// Title of the own-oil reminder screen and the reminders list's action that opens it
  ///
  /// In ar, this message translates to:
  /// **'تذكير جديد'**
  String get newReminder;

  /// Segment for an engine-oil reminder on the new reminder screen
  ///
  /// In ar, this message translates to:
  /// **'زيت ماتور'**
  String get reminderKindEngine;

  /// Segment for a gearbox-oil reminder on the new reminder screen
  ///
  /// In ar, this message translates to:
  /// **'زيت فتيس'**
  String get reminderKindGearbox;

  /// Label of the day the oil was changed, on the new reminder screen
  ///
  /// In ar, this message translates to:
  /// **'يوم التغيير'**
  String get newReminderChangedOn;

  /// Snackbar after a new reminder was saved
  ///
  /// In ar, this message translates to:
  /// **'اتسجل التذكير'**
  String get newReminderSaved;

  /// Tooltip of 06's store button that opens the supplier accounts
  ///
  /// In ar, this message translates to:
  /// **'الموردين'**
  String get suppliersTooltip;

  /// Title of the supplier accounts list
  ///
  /// In ar, this message translates to:
  /// **'حسابات الموردين'**
  String get suppliersTitle;

  /// The supplier list's app-bar button and the title of the new-supplier sheet
  ///
  /// In ar, this message translates to:
  /// **'مورد جديد'**
  String get newSupplier;

  /// Caption over the total the shop owes all its suppliers
  ///
  /// In ar, this message translates to:
  /// **'علينا للموردين'**
  String get suppliersOwedCaption;

  /// Under the total on the supplier list: how many suppliers are still owed out of all of them
  ///
  /// In ar, this message translates to:
  /// **'{owing, plural, =0{مفيش مورد ليه فلوس من {count}} one{مورد واحد من {count} لسه ليه فلوس} two{موردين من {count} لسه ليهم فلوس} few{{owing} موردين من {count} لسه ليهم فلوس} many{{owing} مورد من {count} لسه ليهم فلوس} other{{owing} مورد من {count} لسه ليهم فلوس}}'**
  String suppliersOwing(int owing, int count);

  /// Note over the supplier rows: the largest amount owed comes first
  ///
  /// In ar, this message translates to:
  /// **'مرتبين من الأكتر علينا'**
  String get suppliersSorted;

  /// A supplier row's subtitle while the shop owes it money
  ///
  /// In ar, this message translates to:
  /// **'علينا {amount} ج.م'**
  String supplierOwes(String amount);

  /// Badge on a supplier row the shop owes nothing
  ///
  /// In ar, this message translates to:
  /// **'خالص'**
  String get supplierSettled;

  /// Title of the supplier list's empty state
  ///
  /// In ar, this message translates to:
  /// **'لسه مفيش موردين'**
  String get suppliersEmpty;

  /// Message under the supplier list's empty state
  ///
  /// In ar, this message translates to:
  /// **'ضيف الشركة اللي بتاخد منها زيت بالأجل، وسجّل فواتيرها ودفعاتها، وهتعرف فاضل كام لكل شركة.'**
  String get suppliersEmptyMessage;

  /// Button of the supplier list's empty state that opens the new-supplier sheet
  ///
  /// In ar, this message translates to:
  /// **'ضيف أول مورد'**
  String get suppliersEmptyAction;

  /// The new-supplier sheet's name field
  ///
  /// In ar, this message translates to:
  /// **'اسم المورد'**
  String get supplierName;

  /// The new-supplier sheet's phone field
  ///
  /// In ar, this message translates to:
  /// **'التليفون'**
  String get supplierPhone;

  /// Helper under the new-supplier sheet's old-debt amount
  ///
  /// In ar, this message translates to:
  /// **'لو علينا فلوس للشركة دي من قبل التطبيق'**
  String get supplierOpeningHelper;

  /// The new-supplier sheet's date button: the day the old debt is owed since
  ///
  /// In ar, this message translates to:
  /// **'من يوم {day}'**
  String supplierSince(String day);

  /// Primary button of the new-supplier sheet
  ///
  /// In ar, this message translates to:
  /// **'حفظ المورد'**
  String get saveSupplier;

  /// Title of the new supplier invoice sheet, and the supplier page's button that opens it
  ///
  /// In ar, this message translates to:
  /// **'فاتورة جديدة'**
  String get supplierNewInvoice;

  /// Title of the supplier payment sheet, and the supplier page's button that opens it
  ///
  /// In ar, this message translates to:
  /// **'دفعة'**
  String get supplierPay;

  /// Label over the new supplier invoice sheet's date button
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get supplierDayLabel;

  /// The new supplier invoice sheet's date button while the day is today
  ///
  /// In ar, this message translates to:
  /// **'النهارده، {day}'**
  String supplierToday(String day);

  /// The new supplier invoice sheet's total field
  ///
  /// In ar, this message translates to:
  /// **'إجمالي الفاتورة'**
  String get supplierInvoiceTotal;

  /// The new supplier invoice sheet's field for what was paid with the invoice
  ///
  /// In ar, this message translates to:
  /// **'دفعت كام دلوقتي'**
  String get supplierPaidNow;

  /// Helper under the new supplier invoice sheet's paid-now field
  ///
  /// In ar, this message translates to:
  /// **'لو ما دفعتش حاجة سيبها 0'**
  String get supplierPaidNowHelper;

  /// Chip on the new supplier invoice sheet that fills paid-now with the whole total
  ///
  /// In ar, this message translates to:
  /// **'كله · {amount}'**
  String supplierPayAll(String amount);

  /// Total above the new supplier invoice sheet's button: what the shop will still owe on this invoice
  ///
  /// In ar, this message translates to:
  /// **'هيفضل علينا من الفاتورة دي'**
  String get supplierInvoiceLeft;

  /// Primary button of the new supplier invoice sheet
  ///
  /// In ar, this message translates to:
  /// **'حفظ الفاتورة'**
  String get saveSupplierInvoice;

  /// Under the supplier payment sheet's title: the supplier and what the shop owes it
  ///
  /// In ar, this message translates to:
  /// **'{name} · علينا {amount} ج.م'**
  String supplierPaymentSubtitle(String name, String amount);

  /// A supplier invoice by its day, with the year only when it is not this year's
  ///
  /// In ar, this message translates to:
  /// **'فاتورة {day}'**
  String supplierInvoiceTitle(String day);

  /// A supplier's opening balance, owed from before the app, named in a list of invoices
  ///
  /// In ar, this message translates to:
  /// **'المديونية القديمة'**
  String get supplierOpeningTitle;

  /// Under an invoice in the supplier payment preview: what it owes before the payment
  ///
  /// In ar, this message translates to:
  /// **'متبقي {amount}'**
  String supplierAllocationRemaining(String amount);

  /// Supplier payment sheet: what the shop will owe the supplier once the payment is saved
  ///
  /// In ar, this message translates to:
  /// **'فاضل علينا بعد الدفعة'**
  String get supplierAfterPayment;

  /// Saves the supplier payment
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الدفعة'**
  String get confirmSupplierPayment;

  /// Under a supplier payment that went to one invoice: that invoice's day
  ///
  /// In ar, this message translates to:
  /// **'على فاتورة {day}'**
  String supplierShareOn(String day);

  /// Under a supplier payment that went to the opening balance alone
  ///
  /// In ar, this message translates to:
  /// **'على المديونية القديمة'**
  String get supplierShareOnOpening;

  /// One line of a supplier payment that paid several invoices: the amount and the invoice's day
  ///
  /// In ar, this message translates to:
  /// **'{amount} على فاتورة {day}'**
  String supplierShareLine(String amount, String day);

  /// One line of a supplier payment that paid several invoices: the amount that went to the opening balance
  ///
  /// In ar, this message translates to:
  /// **'{amount} على المديونية القديمة'**
  String supplierShareLineOpening(String amount);

  /// A supplier invoice's total, on its void sheet's card and under its row
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي {total} ج.م'**
  String supplierTotalOf(String total);

  /// What was paid of a supplier invoice's total, on its void sheet's card and under its row
  ///
  /// In ar, this message translates to:
  /// **'الدفع {paid} من {total}'**
  String supplierPaidOf(String paid, String total);

  /// Title of the void supplier invoice sheet, with the invoice's day
  ///
  /// In ar, this message translates to:
  /// **'إلغاء فاتورة {day}'**
  String voidSupplierInvoiceTitle(String day);

  /// Void supplier invoice sheet: the invoice leaves the account and is no longer owed; its payments stay in the history marked void
  ///
  /// In ar, this message translates to:
  /// **'الفاتورة هتتشال من الحساب ومش هتتحسب علينا، ودفعاتها هتفضل في سجل الدفعات مكتوب عليها ملغاة.'**
  String get voidSupplierInvoiceKept;

  /// Title of the void supplier invoice sheet for the supplier's opening balance
  ///
  /// In ar, this message translates to:
  /// **'إلغاء المديونية القديمة'**
  String get voidSupplierOpeningTitle;

  /// Void supplier invoice sheet: what was paid with the invoice is voided along with it
  ///
  /// In ar, this message translates to:
  /// **'اللي دفعته مع الفاتورة هيتلغي: {amount} ج.م'**
  String voidSupplierPaidNow(String amount);

  /// Void supplier invoice sheet: a payment that reached the invoice is voided whole, with its day and amount
  ///
  /// In ar, this message translates to:
  /// **'دفعة {day} هتتلغي كلها: {amount} ج.م'**
  String voidSupplierPaymentWhole(String day, String amount);

  /// Void supplier invoice sheet: another invoice those payments also paid is owed again, by that much
  ///
  /// In ar, this message translates to:
  /// **'فاتورة {day} هترجع علينا {amount} ج.م'**
  String voidSupplierReopens(String day, String amount);

  /// Void supplier invoice sheet: the opening balance those payments also paid is owed again, by that much
  ///
  /// In ar, this message translates to:
  /// **'المديونية القديمة هترجع علينا {amount} ج.م'**
  String voidSupplierReopensOpening(String amount);

  /// Void supplier sheets: what the shop will owe the supplier once the void is done
  ///
  /// In ar, this message translates to:
  /// **'فاضل علينا بعد الإلغاء'**
  String get supplierAfterVoid;

  /// Primary button of the void supplier invoice sheet
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الفاتورة'**
  String get voidSupplierInvoice;

  /// Title and primary button of the void supplier payment sheet
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الدفعة'**
  String get voidSupplierPaymentTitle;

  /// Tooltip of the supplier page's button that dials the supplier
  ///
  /// In ar, this message translates to:
  /// **'اتصال'**
  String get callSupplier;

  /// Caption over what the shop still owes the supplier, on the supplier page
  ///
  /// In ar, this message translates to:
  /// **'فاضل علينا'**
  String get supplierRemaining;

  /// On the supplier page's counter card: how many of the supplier's invoices are still owed
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{مفيش فواتير مفتوحة} one{فاتورة واحدة مفتوحة} two{فاتورتين مفتوحتين} few{{count} فواتير مفتوحة} many{{count} فاتورة مفتوحة} other{{count} فاتورة مفتوحة}}'**
  String supplierOpenCount(int count);

  /// Over the remaining amount at the end of an open supplier invoice row
  ///
  /// In ar, this message translates to:
  /// **'فاضل'**
  String get supplierLeft;

  /// Caption under the supplier page's open invoices: a payment pays the oldest invoice first
  ///
  /// In ar, this message translates to:
  /// **'الدفعة بتسدد الأقدم الأول'**
  String get supplierOldestFirst;

  /// Badge on a supplier payment made with its invoice, which only voiding the invoice voids
  ///
  /// In ar, this message translates to:
  /// **'مع الفاتورة'**
  String get supplierWithInvoice;

  /// Caption under the supplier page's payment history: a payment made with an invoice is voided with that invoice
  ///
  /// In ar, this message translates to:
  /// **'اللي اتدفع مع الفاتورة بيتلغي مع فاتورته'**
  String get supplierWithInvoiceNote;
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
