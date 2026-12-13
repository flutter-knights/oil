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
  String get fieldTooLarge => 'لازم يكون أقل من الإجمالي';

  @override
  String get settingsGallery => 'معرض المكونات';

  @override
  String get increase => 'زوّد';

  @override
  String get decrease => 'قلّل';

  @override
  String get productsSearchHint => 'ابحث بالاسم أو الماركة أو اللزوجة';

  @override
  String get newProduct => 'منتج جديد';

  @override
  String get productsEmpty => 'لسه مفيش منتجات';

  @override
  String get noResults => 'مفيش نتايج';

  @override
  String get saleModeWhole => 'جركن بس';

  @override
  String get saleModeLiter => 'سايب بس';

  @override
  String get saleModeBothBadge => 'جركن + لتر';

  @override
  String productAutoName(String brandGrade, String litres) {
    return '$brandGrade — $litres لتر';
  }

  @override
  String productIdentity(String brand, String grade, String litres) {
    return '$brand · $grade · $litres لتر';
  }

  @override
  String usedOilIdentity(String litres) {
    return '$litres لتر · من غير مخزون';
  }

  @override
  String get usedIdentity => 'هالك · من غير مخزون';

  @override
  String stockJerrycans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جركن',
      many: '$count جركن',
      few: '$count جراكن',
      two: 'جركنين',
      one: 'جركن واحد',
      zero: '0 جركن',
    );
    return '$_temp0';
  }

  @override
  String stockBottles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عبوة',
      many: '$count عبوة',
      few: '$count عبوات',
      two: 'عبوتين',
      one: 'عبوة واحدة',
      zero: '0 عبوة',
    );
    return '$_temp0';
  }

  @override
  String stockLoose(String litres) {
    return '$litres لتر سايب';
  }

  @override
  String stockNegative(String stock) {
    return 'سالب $stock';
  }

  @override
  String stockNegativeLitres(String litres) {
    return 'سالب $litres لتر';
  }

  @override
  String get stockRecount => 'راجع العدّ';

  @override
  String priceJerrycan(String price) {
    return 'جركن $price';
  }

  @override
  String priceBottle(String price) {
    return 'عبوة $price';
  }

  @override
  String priceLitre(String price) {
    return 'لتر $price';
  }

  @override
  String get stoppedProducts => 'منتجات موقوفة';

  @override
  String get stoppedProductsHint => 'مخفية من البيع والنقص · تاريخها محفوظ';

  @override
  String stoppedOn(String date) {
    return 'اتوقف $date';
  }

  @override
  String get stopProductTitle => 'إيقاف المنتج؟';

  @override
  String get stopProductBody => 'هيتخفى من البيع والنقص، وتاريخه محفوظ.';

  @override
  String get stopProduct => 'إيقاف';

  @override
  String get cancel => 'إلغاء';

  @override
  String get productStopped => 'اتوقف المنتج';

  @override
  String get productReactivated => 'اتفعّل المنتج';

  @override
  String get productName => 'اسم المنتج';

  @override
  String autoNameHint(String name) {
    return 'تلقائي: $name';
  }

  @override
  String get autoNameEmpty => 'تلقائي من الماركة واللزوجة والحجم';

  @override
  String get usedOil => 'مستعمل (هالك)';

  @override
  String get usedOilHint =>
      'زيت أو فلاتر مستعملة: من غير مخزون ولا تكلفة، وسعره كله ربح';

  @override
  String get usedPrice => 'السعر';

  @override
  String get brand => 'الماركة';

  @override
  String get grade => 'اللزوجة';

  @override
  String get size => 'الحجم';

  @override
  String get litreUnit => 'لتر';

  @override
  String get saleMode => 'طريقة البيع';

  @override
  String get saleModeBoth => 'الاتنين';

  @override
  String get cost => 'التكلفة';

  @override
  String get wholePrice => 'سعر الجركن';

  @override
  String get literPrice => 'سعر اللتر';

  @override
  String get sealedQty => 'جراكن مقفولة';

  @override
  String get looseLitres => 'لتر سايب';

  @override
  String get minSealed => 'حد النقص';

  @override
  String get saveProduct => 'حفظ المنتج';

  @override
  String get productSaved => 'اتحفظ المنتج';

  @override
  String get matchTitle => 'في منتج موقوف بنفس البيانات';

  @override
  String matchBody(String identity) {
    return '$identity — تفعّله بدل ما تضيف منتج جديد؟';
  }

  @override
  String get reactivateProduct => 'تفعيل المنتج';

  @override
  String get notThisOne => 'لا، منتج جديد';

  @override
  String get saleBadgeCash => 'كاش';

  @override
  String get saleBadgeDebt => 'آجل';

  @override
  String get saleBadgePartial => 'آجل جزئي';

  @override
  String saleSubtitle(int number, String time) {
    return 'فاتورة $number · $time';
  }

  @override
  String salePaidLine(String paid, String remaining) {
    return 'مدفوع $paid · باقي $remaining';
  }

  @override
  String saleLines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صنف',
      many: '$count صنف',
      few: '$count أصناف',
      two: 'صنفين',
      one: 'صنف واحد',
      zero: '0 صنف',
    );
    return '$_temp0';
  }

  @override
  String get dayToday => 'النهارده';

  @override
  String get dayYesterday => 'امبارح';

  @override
  String get previousDay => 'اليوم اللي قبله';

  @override
  String get nextDay => 'اليوم اللي بعده';

  @override
  String get expenseUntitled => 'مصروف';

  @override
  String get newExpense => 'مصروف جديد';

  @override
  String get editExpense => 'تعديل المصروف';

  @override
  String expenseSheetDay(String date) {
    return '$date · بيتسجل على اليوم المعروض';
  }

  @override
  String get amount => 'المبلغ';

  @override
  String get expenseTitle => 'الوصف';

  @override
  String get expenseUsedBefore => 'اتكتب قبل كده';

  @override
  String get expenseUntitledHint => 'لو الوصف فاضي هيتسجل «مصروف»';

  @override
  String get saveExpense => 'حفظ المصروف';

  @override
  String get saveEdit => 'حفظ التعديل';

  @override
  String get delete => 'حذف';

  @override
  String get expenseAction => 'مصروف';

  @override
  String get newSale => 'بيع جديد';

  @override
  String newSaleOnDay(String day) {
    return 'بتاريخ $day';
  }

  @override
  String get salesSearchHint => 'ابحث باسم العميل أو رقم الفاتورة أو اللوحة';

  @override
  String get dayTotal => 'إجمالي اليوم';

  @override
  String get expensesMetric => 'مصروفات';

  @override
  String get deferredMetric => 'آجل';

  @override
  String invoiceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فاتورة',
      many: '$count فاتورة',
      few: '$count فواتير',
      two: 'فاتورتين',
      one: 'فاتورة واحدة',
      zero: '0 فاتورة',
    );
    return '$_temp0';
  }

  @override
  String invoicesHeader(int count) {
    return 'الفواتير · $count';
  }

  @override
  String get noSalesOnDay => 'مفيش فواتير في اليوم ده';

  @override
  String dayExpensesHeader(int count) {
    return 'مصروفات اليوم · $count';
  }

  @override
  String get total => 'الإجمالي';

  @override
  String get expenseSaved => 'اتسجل المصروف';

  @override
  String get expenseDeleted => 'اتمسح المصروف';

  @override
  String saleLineJerrycans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count جركن',
      many: '$count جركن',
      few: '$count جراكن',
      two: '2 جركن',
      one: '1 جركن',
      zero: '0 جركن',
    );
    return '$_temp0';
  }

  @override
  String saleLineBottles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count عبوة',
      many: '$count عبوة',
      few: '$count عبوات',
      two: '2 عبوة',
      one: '1 عبوة',
      zero: '0 عبوة',
    );
    return '$_temp0';
  }

  @override
  String saleLineTimesPrice(String quantity, String price) {
    return '$quantity × $price';
  }

  @override
  String saleLineDiscount(String amount) {
    return 'خصم $amount';
  }

  @override
  String saleLinePriceWas(String price) {
    return 'كان $price';
  }

  @override
  String get saleLineEdit => 'تعديل الصنف';

  @override
  String shortageLitres(String litres) {
    return '$litres لتر';
  }

  @override
  String shortageNote(String available, String after) {
    return 'المتاح $available بس · بعد البيع هيبقى $after';
  }

  @override
  String get shortageTitle => 'المخزون مش كفاية';

  @override
  String get shortageRequested => 'المطلوب';

  @override
  String get shortageAvailable => 'المتاح';

  @override
  String get shortageAfter => 'بعد البيع';

  @override
  String get shortageBody =>
      'الصنف هيتضاف عادي، وهيظهر في «قرب يخلص» بعلامة «بالسالب» لحد ما تراجع العدّ أو تزوّد المخزون.';

  @override
  String get shortageAddAnyway => 'أضِف برضه';

  @override
  String get shortageEditQuantity => 'عدّل الكمية';

  @override
  String get saleLineAddTitle => 'إضافة صنف';

  @override
  String get saleLineProduct => 'الصنف';

  @override
  String saleLineAvailable(String stock) {
    return 'متاح: $stock';
  }

  @override
  String get saleLineUnit => 'نوع البيع';

  @override
  String get saleLineJerrycan => 'جركن';

  @override
  String get saleLineBottle => 'عبوة';

  @override
  String get saleLineLitre => 'لتر';

  @override
  String get saleLineQuantity => 'الكمية';

  @override
  String get saleLineBottlePrice => 'سعر العبوة';

  @override
  String get saleLineListPrice => 'السعر الأساسي';

  @override
  String get saleLineResetPrice => 'رجوع للأساسي';

  @override
  String saleLineDiscountJerrycan(String amount) {
    return 'خصم $amount على الجركن';
  }

  @override
  String saleLineDiscountBottle(String amount) {
    return 'خصم $amount على العبوة';
  }

  @override
  String saleLineDiscountLitre(String amount) {
    return 'خصم $amount على اللتر';
  }

  @override
  String get saleLineTotal => 'إجمالي الصنف';

  @override
  String saleLineSaving(String amount) {
    return 'وفّر $amount';
  }

  @override
  String get saleLineSubmit => 'إضافة للفاتورة';

  @override
  String get newSaleCustomer => 'اسم العميل';

  @override
  String newSaleLinesHeader(int count) {
    return 'الأصناف · $count';
  }

  @override
  String get newSaleAddLine => 'إضافة صنف';

  @override
  String get newSaleNoLines => 'ضيف صنف واحد على الأقل';

  @override
  String get newSalePayment => 'طريقة الدفع';

  @override
  String get newSaleCash => 'كاش';

  @override
  String get newSaleDebt => 'آجل';

  @override
  String get newSaleDebtDetails => 'بيانات الآجل';

  @override
  String get newSalePaidNow => 'المدفوع دلوقتي';

  @override
  String get newSaleRemaining => 'الباقي آجل';

  @override
  String get newSalePlate => 'رقم اللوحة';

  @override
  String get newSaleEarlierPlates => 'لوحات العميل اللي فاتت';

  @override
  String get newSalePhone => 'رقم التليفون';

  @override
  String get newSalePhoneHint => '01xxxxxxxxx';

  @override
  String get newSaleNoPhone => 'من غير تليفون هيبقى صعب تتابع الدين';

  @override
  String newSaleListTotal(String amount) {
    return 'الأصناف $amount قبل الخصم';
  }

  @override
  String newSaleSaving(String amount) {
    return 'وفّر $amount ج.م';
  }

  @override
  String get newSaleSave => 'حفظ وإصدار الفاتورة';

  @override
  String invoiceTitle(int number) {
    return 'فاتورة $number';
  }

  @override
  String get invoicePreview => 'معاينة PDF · A5';

  @override
  String get invoiceShare => 'مشاركة';

  @override
  String get invoiceDone => 'تمام';

  @override
  String get invoiceNumber => 'فاتورة رقم';

  @override
  String get invoiceDate => 'التاريخ';

  @override
  String get invoiceCustomer => 'العميل';

  @override
  String get invoicePrice => 'السعر';

  @override
  String get invoicePaid => 'المدفوع';

  @override
  String get invoiceLoose => 'سايب';

  @override
  String get invoiceThanks => 'شكرًا لتعاملكم معنا';

  @override
  String get fieldAboveRemaining => 'أكبر من المتبقي عليه';

  @override
  String get debtsTotal => 'إجمالي الديون';

  @override
  String get debtsCustomers => 'عدد العملاء';

  @override
  String get debtsSearchHint => 'ابحث بالاسم أو التليفون أو اللوحة';

  @override
  String get debtsOrder => 'مرتبين من الأعلى مديونية';

  @override
  String get debtsEmpty => 'مفيش ديون';

  @override
  String debtorSubtitle(String phone, String invoices) {
    return '$phone · $invoices';
  }

  @override
  String get noPhone => 'بدون تليفون';

  @override
  String get statementTitle => 'كشف حساب';

  @override
  String get callCustomer => 'اتصال';

  @override
  String get whatsapp => 'واتساب';

  @override
  String whatsappStatement(String name, String shop, String amount) {
    return 'أهلًا يا $name، ده كشف حسابك عند $shop. المتبقي عليك $amount ج.م';
  }

  @override
  String whatsappStatementSettled(String name, String shop) {
    return 'أهلًا يا $name، ده كشف حسابك عند $shop. حسابك خالص';
  }

  @override
  String whatsappInvoice(String name, int number, String shop, String total) {
    return 'أهلًا يا $name، دي فاتورتك رقم $number من $shop. الإجمالي $total ج.م';
  }

  @override
  String whatsappDebtInvoice(
    String name,
    int number,
    String shop,
    String total,
    String remaining,
  ) {
    return 'أهلًا يا $name، دي فاتورتك رقم $number من $shop. الإجمالي $total ج.م، والباقي $remaining ج.م';
  }

  @override
  String whatsappBalanceLine(String owed) {
    return 'إجمالي حسابك لحد النهارده: $owed ج.م';
  }

  @override
  String whatsappNextChange(String date) {
    return 'معاد تغيير الزيت الجاي يوم $date تقريبًا، نشوفك بالسلامة';
  }

  @override
  String whatsappNextGearboxChange(String date) {
    return 'معاد تغيير زيت الفتيس الجاي يوم $date تقريبًا';
  }

  @override
  String get statementTotalInvoices => 'إجمالي الفواتير';

  @override
  String get statementTotalPaid => 'إجمالي المدفوع';

  @override
  String get statementTotalRemaining => 'إجمالي المتبقي';

  @override
  String get whatsappSendTitle => 'تبعت إيه على واتساب؟';

  @override
  String get whatsappSendOpen => 'الفواتير اللي عليه';

  @override
  String statementPlateTitle(String plate) {
    return 'فواتير عربية $plate';
  }

  @override
  String get statementAllPlates => 'الكل';

  @override
  String whatsappStatementPlate(
    String name,
    String plate,
    String shop,
    String amount,
  ) {
    return 'أهلًا يا $name، دي فواتير عربية $plate عند $shop. المتبقي عليها $amount ج.م';
  }

  @override
  String whatsappInvoiceWithBalance(String owed) {
    return 'الفاتورة ومعاها إجمالي حسابه ($owed ج.م)';
  }

  @override
  String get whatsappInvoiceOnly => 'الفاتورة بس';

  @override
  String get invoiceAccountTotal => 'إجمالي حسابك لحد النهارده';

  @override
  String get whatsappSendFull => 'كشف حساب كامل';

  @override
  String get statementOwes => 'المتبقي عليه';

  @override
  String openInvoiceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فاتورة مفتوحة',
      many: '$count فاتورة مفتوحة',
      few: '$count فواتير مفتوحة',
      two: 'فاتورتين مفتوحتين',
      one: 'فاتورة واحدة مفتوحة',
      zero: 'مفيش فواتير مفتوحة',
    );
    return '$_temp0';
  }

  @override
  String lastPayment(String day) {
    return 'آخر دفعة $day';
  }

  @override
  String get recordPayment => 'تسجيل دفعة';

  @override
  String get allocationRule =>
      'الدفعة بتتوزع تلقائي من الأقدم للأحدث، أو على فاتورة تختارها';

  @override
  String get openInvoicesHeader => 'الفواتير المفتوحة';

  @override
  String plateLabel(String plate) {
    return 'لوحة $plate';
  }

  @override
  String get invoiceRemaining => 'المتبقي';

  @override
  String invoiceLatestPayment(String amount, String day) {
    return 'دفعة $amount ج.م · $day';
  }

  @override
  String get invoiceNoPayments => 'لسه مفيش دفعات';

  @override
  String get paidOffHeader => 'فواتير خالصة';

  @override
  String paidOffSubtitle(String date, String plate) {
    return '$date · $plate';
  }

  @override
  String get paymentsHeader => 'سجل الدفعات';

  @override
  String paymentTitle(String amount, String day) {
    return '$amount ج.م · $day';
  }

  @override
  String paymentAllocation(String amount, int number) {
    return '$amount على $number';
  }

  @override
  String paymentSingleAllocation(int number) {
    return 'على $number';
  }

  @override
  String get saleBadgePaidOff => 'خالصة';

  @override
  String recordPaymentSubtitle(String name, String amount) {
    return '$name · عليه $amount ج.م';
  }

  @override
  String payAll(String amount) {
    return 'كل المتبقي · $amount';
  }

  @override
  String get allocationHeader => 'التوزيع · الأقدم الأول';

  @override
  String allocationSubtitle(String day, String amount) {
    return '$day · متبقي $amount';
  }

  @override
  String get allocationCloses => 'هتتقفل';

  @override
  String allocationLeft(String amount) {
    return 'يفضل $amount ج.م';
  }

  @override
  String get owesAfterPayment => 'المتبقي عليه بعد الدفعة';

  @override
  String get confirmPayment => 'تأكيد الدفعة';

  @override
  String collectionSaved(String amount) {
    return 'اتسجلت دفعة $amount ج.م';
  }

  @override
  String collectionSavedClosedOne(String amount, int number) {
    return 'اتسجلت دفعة $amount ج.م · فاتورة $number اتقفلت';
  }

  @override
  String collectionSavedClosedMany(String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فاتورة اتقفلت',
      many: '$count فاتورة اتقفلت',
      few: '$count فواتير اتقفلت',
      two: 'فاتورتين اتقفلوا',
      one: 'فاتورة واحدة اتقفلت',
      zero: '0 فاتورة اتقفلت',
    );
    return 'اتسجلت دفعة $amount ج.م · $_temp0';
  }

  @override
  String get homeDebts => 'الديون المستحقة';

  @override
  String homeDebtors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'على $count عميل',
      many: 'على $count عميل',
      few: 'على $count عملاء',
      two: 'على عميلين',
      one: 'على عميل واحد',
      zero: 'مفيش ديون',
    );
    return '$_temp0';
  }

  @override
  String get homeCustomers => 'العملاء';

  @override
  String get homeThisMonth => 'الشهر ده';

  @override
  String get lowStockHeader => 'قرب يخلص';

  @override
  String get viewAll => 'عرض الكل';

  @override
  String get lowStockNegative => 'بالسالب';

  @override
  String lowStockMin(int threshold) {
    return 'الحد $threshold';
  }

  @override
  String get lowStockFooter =>
      'النقص بالجراكن المقفولة · «بالسالب» = راجع العدّ';

  @override
  String get homeTopDebtors => 'أكتر ناس عليهم فلوس';

  @override
  String get homeTodaySoFar => 'النهارده لحد دلوقتي';

  @override
  String homeCashDebt(String cash, String debt) {
    return 'كاش $cash · آجل $debt';
  }

  @override
  String get homeMonthVsLast => 'الشهر ده مقابل اللي فات';

  @override
  String homeLastMonth(String net) {
    return 'الشهر اللي فات $net';
  }

  @override
  String homeMonthUp(String amount) {
    return 'أكتر بـ $amount';
  }

  @override
  String homeMonthDown(String amount) {
    return 'أقل بـ $amount';
  }

  @override
  String get homeMonthSame => 'زي اللي فات';

  @override
  String get settingsShop => 'بيانات المحل';

  @override
  String settingsShopSubtitle(String name, String phone) {
    return '$name · $phone';
  }

  @override
  String get settingsOnInvoice => 'على الفاتورة';

  @override
  String get settingsCurrency => 'العملة';

  @override
  String get settingsCurrencyValue => 'جنيه مصري · ج.م';

  @override
  String get settingsMinSealed => 'حد النقص الافتراضي';

  @override
  String get settingsMinSealedHint => 'للمنتجات الجديدة · بالجراكن';

  @override
  String get shopName => 'اسم المحل';

  @override
  String get shopPhone => 'التليفون';

  @override
  String get shopAddress => 'العنوان';

  @override
  String get save => 'حفظ';

  @override
  String get shopSaved => 'اتحفظت بيانات المحل';

  @override
  String get exportTitle => 'تصدير Excel';

  @override
  String get exportStock => 'المخزون';

  @override
  String get exportShortages => 'النواقص';

  @override
  String get exportProfits => 'الأرباح';

  @override
  String get exportDaily => 'ملخص يومي';

  @override
  String get exportProfitByInvoice => 'الأرباح بالفاتورة';

  @override
  String get exportExpenses => 'المصروفات';

  @override
  String get exportSalesProfit => 'ربح المبيعات';

  @override
  String get exportNet => 'الصافي';

  @override
  String get exportTime => 'الوقت';

  @override
  String get exportInvoice => 'فاتورة';

  @override
  String get exportSaleType => 'النوع';

  @override
  String get exportSealed => 'المقفول';

  @override
  String get exportUnitPrice => 'سعر الجركن/العبوة';

  @override
  String get profitsLoss => 'خسارة';

  @override
  String get homeProfit => 'صافي ربح النهارده';

  @override
  String get homeLoss => 'خسارة النهارده';

  @override
  String get periodDay => 'يوم';

  @override
  String get periodWeek => 'أسبوع';

  @override
  String get periodMonth => 'شهر';

  @override
  String get thisWeek => 'الأسبوع ده';

  @override
  String weekOf(String date) {
    return 'أسبوع $date';
  }

  @override
  String periodRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get previousWeek => 'الأسبوع اللي قبله';

  @override
  String get nextWeek => 'الأسبوع اللي بعده';

  @override
  String get previousMonth => 'الشهر اللي قبله';

  @override
  String get nextMonth => 'الشهر اللي بعده';

  @override
  String profitsDayLine(String profit, String expenses) {
    return 'ربح المبيعات $profit · المصروفات $expenses';
  }

  @override
  String get backupTitle => 'النسخ الاحتياطي · Google Drive';

  @override
  String backupLast(String when) {
    return 'آخر نسخة: $when';
  }

  @override
  String backupDayTime(String day, String time) {
    return '$day $time';
  }

  @override
  String get backupNever => 'لسه ما اتعملتش نسخة';

  @override
  String get backupRunning => 'بيتنسخ دلوقتي…';

  @override
  String get backupRestoring => 'بيسترجع النسخة…';

  @override
  String get backupWaiting => 'هيتنسخ أول ما النت يرجع';

  @override
  String get backupFailedLine => 'آخر محاولة نسخ ما نجحتش';

  @override
  String get backupNote => 'بيحتفظ بآخر 3 نسخ · بيكمل لوحده أول ما النت يرجع';

  @override
  String get backupNow => 'نسخ دلوقتي';

  @override
  String get backupRestore => 'استرجاع نسخة';

  @override
  String get backupDone => 'اتعملت نسخة احتياطية';

  @override
  String get backupRestored => 'اترجعت النسخة';

  @override
  String get backupChoose => 'اختار نسخة';

  @override
  String get backupNoCopies => 'مفيش نسخ على حساب جوجل ده';

  @override
  String get restoreConfirmTitle => 'ترجّع النسخة دي؟';

  @override
  String get restoreConfirmBody =>
      'كل بيانات المحل اللي على الموبايل ده هتتمسح وتتبدّل ببيانات النسخة دي.';

  @override
  String get restorePendingWarning =>
      'في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.';

  @override
  String get backupFoundTitle => 'في نسخ على الحساب ده';

  @override
  String backupFoundBody(String when) {
    return 'آخر نسخة: $when. لو نسخت الموبايل ده، نسخه هتاخد مكان القديمة.';
  }

  @override
  String get backupThisPhone => 'نسخ الموبايل ده';

  @override
  String backupPill(String when) {
    return 'آخر نسخة $when';
  }

  @override
  String get backupPillOff => 'فعّل النسخ';

  @override
  String get backupPillFailed => 'النسخ واقف';

  @override
  String get backupPillWaiting => 'في انتظار النسخ';

  @override
  String get backupPillRunning => 'بيتنسخ…';

  @override
  String get backupUnsaved => 'في تغييرات لسه ما اتنسختش';

  @override
  String get networkError => 'مفيش نت، اتأكد من الاتصال وحاول تاني';

  @override
  String get googleAccountError => 'ما قدرناش نوصل لحساب جوجل، حاول تاني';

  @override
  String get backupIncompatible => 'النسخة دي معمولة بإصدار تاني من البرنامج';

  @override
  String get backupInvalid => 'الملف ده مش نسخة سليمة';

  @override
  String get barcode => 'الباركود';

  @override
  String get scanBarcode => 'امسح الباركود';

  @override
  String get pickContact => 'اختار من جهات الاتصال';

  @override
  String get scanHint => 'وجّه الكاميرا على الباركود';

  @override
  String get torchOn => 'شغّل الفلاش';

  @override
  String get torchOff => 'اقفل الفلاش';

  @override
  String get cameraDenied => 'مفيش إذن للكاميرا';

  @override
  String get cameraDeniedBody =>
      'اسمح للبرنامج يستخدم الكاميرا من إعدادات الموبايل، أو اكتب الباركود بإيدك';

  @override
  String get cameraUnavailable => 'الكاميرا مش شغالة';

  @override
  String get scanTypeInstead => 'اكتبه بإيدك';

  @override
  String get fieldBarcodeTaken => 'الباركود ده على منتج تاني';

  @override
  String get fieldUnknownBarcode => 'مفيش منتج بالباركود ده';

  @override
  String get fieldAddedRequired => 'زوّد كمية أول';

  @override
  String get restock => 'توريد';

  @override
  String get restockConfirm => 'زوّد المخزون';

  @override
  String get restockSaved => 'المخزون اتزوّد';

  @override
  String get restockArrived => 'الكمية اللي جت';

  @override
  String get addedSealed => 'الكمية المضافة';

  @override
  String get restockCostField => 'سعر التوريد';

  @override
  String get restockCostHelper => 'ده بيبقى آخر سعر للتكلفة';

  @override
  String get afterRestock => 'بعد التوريد';

  @override
  String get restockNotFound => 'المنتج ده مش موجود';

  @override
  String get editProductTitle => 'تعديل المنتج';

  @override
  String get saveChanges => 'حفظ التعديلات';

  @override
  String get changesSaved => 'اتحفظت التعديلات';

  @override
  String get editStoppedTitle => 'المنتج ده موقوف';

  @override
  String get editStoppedBody => 'مخفي من البيع والنقص — فعّله تاني علشان يرجع.';

  @override
  String get lockedByHistory => 'مش بيتغير — مربوط بفواتير قديمة';

  @override
  String get stockEditHint => 'المخزون بيتعدّل من توريد أو جرد';

  @override
  String get fieldDuplicateProduct => 'فيه منتج بنفس الماركة واللزوجة والحجم';

  @override
  String get recountTitle => 'جرد المخزون';

  @override
  String get recountActual => 'العدد الفعلي';

  @override
  String get recountHelp =>
      'عُدّ اللي على الرف دلوقتي واكتب العدد الصح — ده هيصلّح المخزون المسجّل';

  @override
  String get recountCurrent => 'دلوقتي';

  @override
  String get afterRecount => 'بعد الجرد';

  @override
  String get recountNoChange => 'العدد زي المسجّل — مفيش حاجة هتتغير';

  @override
  String get recountSave => 'حفظ الجرد';

  @override
  String get recountSaved => 'اتظبط المخزون';

  @override
  String get recountConfirmTitle => 'الفرق كبير شوية';

  @override
  String recountConfirmBody(String from, String to) {
    return 'المسجّل $from والفعلي $to — تأكد إنك عدّيت صح قبل ما تحفظ';
  }

  @override
  String get recountConfirmReview => 'راجع تاني';

  @override
  String get productActions => 'إجراءات المنتج';

  @override
  String get voidSaleTitle => 'إلغاء الفاتورة';

  @override
  String get voidSaleConfirm => 'ألغِ الفاتورة';

  @override
  String get voidSaleKeep => 'سيبها';

  @override
  String get saleVoided => 'اتلغت الفاتورة';

  @override
  String get voidedBadge => 'ملغاة';

  @override
  String get collectionVoidTitle => 'إلغاء التحصيل';

  @override
  String get collectionVoidConfirm => 'ألغِ التحصيل';

  @override
  String get owesAfterVoid => 'المتبقي عليه بعد الإلغاء';

  @override
  String get reopenHeader => 'الفواتير اللي كان عليها التحصيل ده';

  @override
  String get invoiceReopens => 'هتتفتح تاني';

  @override
  String invoiceKeepsOwing(String amount) {
    return 'يبقى عليها $amount ج.م';
  }

  @override
  String get collectionVoided => 'اتلغى التحصيل';

  @override
  String get oldestFirstMode => 'الأقدم الأول';

  @override
  String get chooseInvoiceMode => 'اختار فاتورة';

  @override
  String onInvoice(int number) {
    return 'على فاتورة $number';
  }

  @override
  String get invoiceClosed => 'الفاتورة دي مش مفتوحة للمبلغ ده';

  @override
  String voidSaleReopens(String invoices) {
    return 'وهترجع عليها فلوس تاني: $invoices';
  }

  @override
  String get directedAllocationHeader => 'التوزيع · على الفاتورة المختارة';

  @override
  String get fieldAboveInvoiceRemaining => 'أكبر من المتبقي على الفاتورة دي';

  @override
  String get voidSaleStock => 'الكميات هترجع للمخزون.';

  @override
  String get voidSaleNoStock => 'المخزون مش هيتأثر.';

  @override
  String get voidSaleDownPayment => 'المقدّم اللي اتدفع وقت البيع هيتلغي.';

  @override
  String get voidSaleCollections => 'التحصيل اللي اتدفع عليها هيتلغي.';

  @override
  String get voidSaleMarked => 'الفاتورة هتفضل في المبيعات مكتوب عليها ملغاة.';

  @override
  String get goBack => 'رجوع';

  @override
  String get downPaymentNoVoidHint => 'المقدّم بيتلغي مع الفاتورة';

  @override
  String get byPiece => 'بيتباع بالقطعة';

  @override
  String get byPieceHint => 'زي الفلاتر: اسم عام بسعر وتكلفة متوسطين';

  @override
  String get pieceIdentity => 'سعر وتكلفة متوسطين';

  @override
  String get saleModePiece => 'بالقطعة';

  @override
  String get averageCost => 'متوسط التكلفة';

  @override
  String get averagePrice => 'متوسط السعر';

  @override
  String get pieceCount => 'العدد';

  @override
  String get piecePrice => 'سعر القطعة';

  @override
  String get saleLinePiece => 'قطعة';

  @override
  String pricePiece(String price) {
    return 'القطعة $price';
  }

  @override
  String saleLineDiscountPiece(String amount) {
    return 'خصم $amount على القطعة';
  }

  @override
  String stockPieces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count قطعة',
      many: '$count قطعة',
      few: '$count قطع',
      two: 'قطعتين',
      one: 'قطعة واحدة',
      zero: '0 قطعة',
    );
    return '$_temp0';
  }

  @override
  String saleLinePieces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count قطعة',
      many: '$count قطعة',
      few: '$count قطع',
      two: '2 قطعة',
      one: '1 قطعة',
      zero: '0 قطعة',
    );
    return '$_temp0';
  }

  @override
  String get fieldDuplicateName => 'فيه صنف بنفس الاسم';

  @override
  String get fieldCostAbovePrice => 'التكلفة أعلى من سعر البيع';

  @override
  String get fieldPriceBelowCost => 'السعر أقل من التكلفة';

  @override
  String fieldPriceBelowCostOf(String cost) {
    return 'السعر أقل من التكلفة — التكلفة $cost ج.م';
  }

  @override
  String get fieldDuplicateSupplier => 'فيه مورد بالاسم ده';

  @override
  String get fieldAboveTotal => 'أكبر من إجمالي الفاتورة';

  @override
  String get fieldAboveOwed => 'أكبر من اللي علينا';

  @override
  String get openingDebt => 'مديونية قديمة';

  @override
  String get openingDebtTitle => 'تسجيل مديونية قديمة';

  @override
  String get openingDebtSince => 'تاريخ المديونية';

  @override
  String get openingDebtHint =>
      'بتتسجل على العميل في صفحة الديون، ومش بتتحسب في المبيعات ولا الأرباح';

  @override
  String get openingDebtSaved => 'اتسجلت المديونية';

  @override
  String get voidOpeningDebt =>
      'المديونية هتتشال من حساب العميل، ومش بتظهر في المبيعات.';

  @override
  String get undo => 'تراجع';

  @override
  String reminderMessageFirst(
    String name,
    String shop,
    String plate,
    String date,
  ) {
    return 'أهلًا يا $name، معاك $shop. آخر مرة غيّرنا زيت عربية $plate كانت يوم $date، ومعاد التغيير الجاي قرّب تقريبًا. تنوّرنا في أي وقت.';
  }

  @override
  String reminderMessageFirstNoPlate(String name, String shop, String date) {
    return 'أهلًا يا $name، معاك $shop. آخر مرة غيّرنا زيت عربيتك كانت يوم $date، ومعاد التغيير الجاي قرّب تقريبًا. تنوّرنا في أي وقت.';
  }

  @override
  String reminderMessageGearbox(
    String name,
    String shop,
    String plate,
    String date,
  ) {
    return 'أهلًا يا $name، معاك $shop. آخر مرة غيّرنا زيت فتيس عربية $plate كانت يوم $date، ومعاد تغيير زيت الفتيس الجاي قرّب تقريبًا. تنوّرنا في أي وقت.';
  }

  @override
  String reminderMessageGearboxNoPlate(String name, String shop, String date) {
    return 'أهلًا يا $name، معاك $shop. آخر مرة غيّرنا زيت فتيس عربيتك كانت يوم $date، ومعاد تغيير زيت الفتيس الجاي قرّب تقريبًا. تنوّرنا في أي وقت.';
  }

  @override
  String get reminderGearboxTag => 'فتيس';

  @override
  String get reminderOwnOil => 'زيت العميل';

  @override
  String get reminderSwitch => 'فكّرني بتغيير الزيت';

  @override
  String get reminderSwitchGearbox => 'فكّرني بتغيير زيت الفتيس';

  @override
  String get reminderSpanTwoWeeks => 'أسبوعين';

  @override
  String reminderSpanMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count شهر',
      many: '$count شهر',
      few: '$count شهور',
      two: 'شهرين',
      one: 'شهر',
      zero: '0 شهر',
    );
    return '$_temp0';
  }

  @override
  String get reminderSpanYear => 'سنة';

  @override
  String get reminderPickDay => 'اختار يوم';

  @override
  String reminderDueLine(String date) {
    return 'معاد التغيير الجاي: يوم $date تقريبًا';
  }

  @override
  String get reminderNextTitle => 'معاد التغيير الجاي';

  @override
  String get reminderNextTitleGearbox => 'معاد تغيير الفتيس الجاي';

  @override
  String reminderDueDay(String date) {
    return 'يوم $date تقريبًا';
  }

  @override
  String get reminderNoPhone => 'من غير رقم مش هنقدر نبعتله تذكير';

  @override
  String get reminderNone => 'من غير تذكير';

  @override
  String get reminderAdd => 'ضيف تذكير';

  @override
  String get reminderEdit => 'تعديل';

  @override
  String get reminderSent => 'اتبعت';

  @override
  String get reminderSave => 'حفظ';

  @override
  String get reminderSheetTitle => 'تذكير تغيير الزيت';

  @override
  String get reminderSheetTitleGearbox => 'تذكير تغيير زيت الفتيس';

  @override
  String get remindersTitle => 'معادهم للتغيير';

  @override
  String get remindersNoPhone => 'من غير رقم';

  @override
  String get reminderNotified => 'تم التنبيه';

  @override
  String get remindersEmpty => 'محدش معاده دلوقتي';

  @override
  String get remindersEmptyHint => 'لما يقرّب معاد حد هيظهر هنا';

  @override
  String get reminderAddPhone => 'زوّد رقمه';

  @override
  String get reminderChange => 'غيّر المعاد';

  @override
  String get reminderRemove => 'شيل';

  @override
  String get reminderDueToday => 'المعاد النهارده';

  @override
  String get reminderDueTomorrow => 'المعاد بكره';

  @override
  String reminderDueIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'المعاد بعد $count يوم',
      many: 'المعاد بعد $count يوم',
      few: 'المعاد بعد $count أيام',
      two: 'المعاد بعد يومين',
      one: 'المعاد بعد يوم',
      zero: 'المعاد النهارده',
    );
    return '$_temp0';
  }

  @override
  String reminderOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'المعاد عدّى من $count يوم',
      many: 'المعاد عدّى من $count يوم',
      few: 'المعاد عدّى من $count أيام',
      two: 'المعاد عدّى من يومين',
      one: 'المعاد عدّى من يوم',
      zero: 'المعاد النهارده',
    );
    return '$_temp0';
  }

  @override
  String reminderOpened(String name) {
    return 'فتحنا واتساب لـ $name';
  }

  @override
  String reminderRemoved(String name) {
    return 'شلنا تذكير $name';
  }

  @override
  String get newReminder => 'تذكير جديد';

  @override
  String get reminderKindEngine => 'زيت ماتور';

  @override
  String get reminderKindGearbox => 'زيت فتيس';

  @override
  String get newReminderChangedOn => 'يوم التغيير';

  @override
  String get newReminderSaved => 'اتسجل التذكير';

  @override
  String get suppliersTooltip => 'الموردين';

  @override
  String get suppliersTitle => 'حسابات الموردين';

  @override
  String get newSupplier => 'مورد جديد';

  @override
  String get suppliersOwedCaption => 'علينا للموردين';

  @override
  String suppliersOwing(int owing, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      owing,
      locale: localeName,
      other: '$owing مورد من $count لسه ليهم فلوس',
      many: '$owing مورد من $count لسه ليهم فلوس',
      few: '$owing موردين من $count لسه ليهم فلوس',
      two: 'موردين من $count لسه ليهم فلوس',
      one: 'مورد واحد من $count لسه ليه فلوس',
      zero: 'مفيش مورد ليه فلوس من $count',
    );
    return '$_temp0';
  }

  @override
  String get suppliersSorted => 'مرتبين من الأكتر علينا';

  @override
  String supplierOwes(String amount) {
    return 'علينا $amount ج.م';
  }

  @override
  String get supplierSettled => 'خالص';

  @override
  String get suppliersEmpty => 'لسه مفيش موردين';

  @override
  String get suppliersEmptyMessage =>
      'ضيف الشركة اللي بتاخد منها زيت بالأجل، وسجّل فواتيرها ودفعاتها، وهتعرف فاضل كام لكل شركة.';

  @override
  String get suppliersEmptyAction => 'ضيف أول مورد';

  @override
  String get supplierName => 'اسم المورد';

  @override
  String get supplierPhone => 'التليفون';

  @override
  String get supplierOpeningHelper => 'لو علينا فلوس للشركة دي من قبل التطبيق';

  @override
  String supplierSince(String day) {
    return 'من يوم $day';
  }

  @override
  String get saveSupplier => 'حفظ المورد';

  @override
  String get supplierNewInvoice => 'فاتورة جديدة';

  @override
  String get supplierPay => 'دفعة';

  @override
  String get supplierDayLabel => 'اليوم';

  @override
  String supplierToday(String day) {
    return 'النهارده، $day';
  }

  @override
  String get supplierInvoiceTotal => 'إجمالي الفاتورة';

  @override
  String get supplierPaidNow => 'دفعت كام دلوقتي';

  @override
  String get supplierPaidNowHelper => 'لو ما دفعتش حاجة سيبها 0';

  @override
  String supplierPayAll(String amount) {
    return 'كله · $amount';
  }

  @override
  String get supplierInvoiceLeft => 'هيفضل علينا من الفاتورة دي';

  @override
  String get saveSupplierInvoice => 'حفظ الفاتورة';

  @override
  String supplierPaymentSubtitle(String name, String amount) {
    return '$name · علينا $amount ج.م';
  }

  @override
  String supplierInvoiceTitle(String day) {
    return 'فاتورة $day';
  }

  @override
  String get supplierOpeningTitle => 'المديونية القديمة';

  @override
  String supplierAllocationRemaining(String amount) {
    return 'متبقي $amount';
  }

  @override
  String get supplierAfterPayment => 'فاضل علينا بعد الدفعة';

  @override
  String get confirmSupplierPayment => 'تأكيد الدفعة';

  @override
  String supplierShareOn(String day) {
    return 'على فاتورة $day';
  }

  @override
  String get supplierShareOnOpening => 'على المديونية القديمة';

  @override
  String supplierShareLine(String amount, String day) {
    return '$amount على فاتورة $day';
  }

  @override
  String supplierShareLineOpening(String amount) {
    return '$amount على المديونية القديمة';
  }

  @override
  String supplierTotalOf(String total) {
    return 'الإجمالي $total ج.م';
  }

  @override
  String supplierPaidOf(String paid, String total) {
    return 'الدفع $paid من $total';
  }

  @override
  String voidSupplierInvoiceTitle(String day) {
    return 'إلغاء فاتورة $day';
  }

  @override
  String get voidSupplierInvoiceKept =>
      'الفاتورة هتتشال من الحساب ومش هتتحسب علينا، ودفعاتها هتفضل في سجل الدفعات مكتوب عليها ملغاة.';

  @override
  String get voidSupplierOpeningTitle => 'إلغاء المديونية القديمة';

  @override
  String voidSupplierPaidNow(String amount) {
    return 'اللي دفعته مع الفاتورة هيتلغي: $amount ج.م';
  }

  @override
  String voidSupplierPaymentWhole(String day, String amount) {
    return 'دفعة $day هتتلغي كلها: $amount ج.م';
  }

  @override
  String voidSupplierReopens(String day, String amount) {
    return 'فاتورة $day هترجع علينا $amount ج.م';
  }

  @override
  String voidSupplierReopensOpening(String amount) {
    return 'المديونية القديمة هترجع علينا $amount ج.م';
  }

  @override
  String get supplierAfterVoid => 'فاضل علينا بعد الإلغاء';

  @override
  String get voidSupplierInvoice => 'إلغاء الفاتورة';

  @override
  String get voidSupplierPaymentTitle => 'إلغاء الدفعة';

  @override
  String get callSupplier => 'اتصال';

  @override
  String get supplierRemaining => 'فاضل علينا';

  @override
  String supplierOpenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فاتورة مفتوحة',
      many: '$count فاتورة مفتوحة',
      few: '$count فواتير مفتوحة',
      two: 'فاتورتين مفتوحتين',
      one: 'فاتورة واحدة مفتوحة',
      zero: 'مفيش فواتير مفتوحة',
    );
    return '$_temp0';
  }

  @override
  String get supplierLeft => 'فاضل';

  @override
  String get supplierOldestFirst => 'الدفعة بتسدد الأقدم الأول';

  @override
  String get supplierWithInvoice => 'مع الفاتورة';

  @override
  String get supplierWithInvoiceNote =>
      'اللي اتدفع مع الفاتورة بيتلغي مع فاتورته';
}
