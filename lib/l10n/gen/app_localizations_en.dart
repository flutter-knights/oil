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
  String get fieldTooLarge => 'Must be less than the total';

  @override
  String get settingsGallery => 'Widget gallery';

  @override
  String get increase => 'Increase';

  @override
  String get decrease => 'Decrease';

  @override
  String get productsSearchHint => 'Search by name, brand or grade';

  @override
  String get newProduct => 'New product';

  @override
  String get productsEmpty => 'No products yet';

  @override
  String get noResults => 'No results';

  @override
  String get saleModeWhole => 'Sealed only';

  @override
  String get saleModeLiter => 'Loose only';

  @override
  String get saleModeBothBadge => 'Sealed + litre';

  @override
  String productAutoName(String brandGrade, String litres) {
    return '$brandGrade — $litres L';
  }

  @override
  String productIdentity(String brand, String grade, String litres) {
    return '$brand · $grade · $litres L';
  }

  @override
  String usedOilIdentity(String litres) {
    return '$litres L · no stock';
  }

  @override
  String get usedIdentity => 'Scrap · no stock';

  @override
  String stockJerrycans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jerrycans',
      one: '1 jerrycan',
    );
    return '$_temp0';
  }

  @override
  String stockBottles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bottles',
      one: '1 bottle',
    );
    return '$_temp0';
  }

  @override
  String stockLoose(String litres) {
    return '$litres L loose';
  }

  @override
  String stockNegative(String stock) {
    return 'minus $stock';
  }

  @override
  String stockNegativeLitres(String litres) {
    return 'minus $litres L';
  }

  @override
  String get stockRecount => 'recount';

  @override
  String priceJerrycan(String price) {
    return 'jerrycan $price';
  }

  @override
  String priceBottle(String price) {
    return 'bottle $price';
  }

  @override
  String priceLitre(String price) {
    return 'litre $price';
  }

  @override
  String get stoppedProducts => 'Stopped products';

  @override
  String get stoppedProductsHint =>
      'Hidden from sales and shortages · history kept';

  @override
  String stoppedOn(String date) {
    return 'Stopped $date';
  }

  @override
  String get stopProductTitle => 'Stop this product?';

  @override
  String get stopProductBody =>
      'It leaves sales and shortages; its history stays.';

  @override
  String get stopProduct => 'Stop';

  @override
  String get cancel => 'Cancel';

  @override
  String get productStopped => 'Product stopped';

  @override
  String get productReactivated => 'Product reactivated';

  @override
  String get productName => 'Product name';

  @override
  String autoNameHint(String name) {
    return 'Automatic: $name';
  }

  @override
  String get autoNameEmpty => 'Automatic from brand, grade and size';

  @override
  String get usedOil => 'Used (scrap)';

  @override
  String get usedOilHint =>
      'Used oil or filters: no stock and no cost, so all of its price is profit';

  @override
  String get usedPrice => 'Price';

  @override
  String get brand => 'Brand';

  @override
  String get grade => 'Grade';

  @override
  String get size => 'Size';

  @override
  String get litreUnit => 'L';

  @override
  String get saleMode => 'Sold as';

  @override
  String get saleModeBoth => 'Both';

  @override
  String get cost => 'Cost';

  @override
  String get wholePrice => 'Jerrycan price';

  @override
  String get literPrice => 'Litre price';

  @override
  String get sealedQty => 'Sealed jerrycans';

  @override
  String get looseLitres => 'Loose litres';

  @override
  String get minSealed => 'Shortage at';

  @override
  String get saveProduct => 'Save product';

  @override
  String get productSaved => 'Product saved';

  @override
  String get matchTitle => 'A stopped product has the same details';

  @override
  String matchBody(String identity) {
    return '$identity — reactivate it instead of adding a new one?';
  }

  @override
  String get reactivateProduct => 'Reactivate it';

  @override
  String get notThisOne => 'No, a new product';

  @override
  String get saleBadgeCash => 'Cash';

  @override
  String get saleBadgeDebt => 'Deferred';

  @override
  String get saleBadgePartial => 'Part paid';

  @override
  String saleSubtitle(int number, String time) {
    return 'Invoice $number · $time';
  }

  @override
  String salePaidLine(String paid, String remaining) {
    return 'Paid $paid · $remaining left';
  }

  @override
  String saleLines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get dayToday => 'Today';

  @override
  String get dayYesterday => 'Yesterday';

  @override
  String get previousDay => 'Previous day';

  @override
  String get nextDay => 'Next day';

  @override
  String get expenseUntitled => 'Expense';

  @override
  String get newExpense => 'New expense';

  @override
  String get editExpense => 'Edit expense';

  @override
  String expenseSheetDay(String date) {
    return '$date · recorded on the day shown';
  }

  @override
  String get amount => 'Amount';

  @override
  String get expenseTitle => 'Description';

  @override
  String get expenseUsedBefore => 'Used before';

  @override
  String get expenseUntitledHint => 'Left empty, it is saved as “Expense”';

  @override
  String get saveExpense => 'Save expense';

  @override
  String get saveEdit => 'Save changes';

  @override
  String get delete => 'Delete';

  @override
  String get expenseAction => 'Expense';

  @override
  String get newSale => 'New sale';

  @override
  String newSaleOnDay(String day) {
    return 'Dated $day';
  }

  @override
  String get salesSearchHint => 'Search by customer, invoice number or plate';

  @override
  String get dayTotal => 'Day total';

  @override
  String get expensesMetric => 'Expenses';

  @override
  String get deferredMetric => 'Deferred';

  @override
  String invoiceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invoices',
      one: '1 invoice',
    );
    return '$_temp0';
  }

  @override
  String invoicesHeader(int count) {
    return 'Invoices · $count';
  }

  @override
  String get noSalesOnDay => 'No invoices on this day';

  @override
  String dayExpensesHeader(int count) {
    return 'Day\'s expenses · $count';
  }

  @override
  String get total => 'Total';

  @override
  String get expenseSaved => 'Expense recorded';

  @override
  String get expenseDeleted => 'Expense deleted';

  @override
  String saleLineJerrycans(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jerrycans',
      one: '1 jerrycan',
    );
    return '$_temp0';
  }

  @override
  String saleLineBottles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bottles',
      one: '1 bottle',
    );
    return '$_temp0';
  }

  @override
  String saleLineTimesPrice(String quantity, String price) {
    return '$quantity × $price';
  }

  @override
  String saleLineDiscount(String amount) {
    return '$amount off';
  }

  @override
  String saleLinePriceWas(String price) {
    return 'was $price';
  }

  @override
  String get saleLineEdit => 'Edit item';

  @override
  String shortageLitres(String litres) {
    return '$litres L';
  }

  @override
  String shortageNote(String available, String after) {
    return 'Only $available available · $after after the sale';
  }

  @override
  String get shortageTitle => 'Not enough stock';

  @override
  String get shortageRequested => 'Requested';

  @override
  String get shortageAvailable => 'Available';

  @override
  String get shortageAfter => 'After the sale';

  @override
  String get shortageBody =>
      'The item is added anyway and shows under “Running low” marked “negative” until you recount or add stock.';

  @override
  String get shortageAddAnyway => 'Add anyway';

  @override
  String get shortageEditQuantity => 'Change quantity';

  @override
  String get saleLineAddTitle => 'Add item';

  @override
  String get saleLineProduct => 'Item';

  @override
  String saleLineAvailable(String stock) {
    return 'In stock: $stock';
  }

  @override
  String get saleLineUnit => 'Sold by';

  @override
  String get saleLineJerrycan => 'Jerrycan';

  @override
  String get saleLineBottle => 'Bottle';

  @override
  String get saleLineLitre => 'Litre';

  @override
  String get saleLineQuantity => 'Quantity';

  @override
  String get saleLineBottlePrice => 'Bottle price';

  @override
  String get saleLineListPrice => 'List price';

  @override
  String get saleLineResetPrice => 'Back to list price';

  @override
  String saleLineDiscountJerrycan(String amount) {
    return '$amount off each jerrycan';
  }

  @override
  String saleLineDiscountBottle(String amount) {
    return '$amount off each bottle';
  }

  @override
  String saleLineDiscountLitre(String amount) {
    return '$amount off each litre';
  }

  @override
  String get saleLineTotal => 'Item total';

  @override
  String saleLineSaving(String amount) {
    return 'Save $amount';
  }

  @override
  String get saleLineSubmit => 'Add to invoice';

  @override
  String get newSaleCustomer => 'Customer name';

  @override
  String newSaleLinesHeader(int count) {
    return 'Items · $count';
  }

  @override
  String get newSaleAddLine => 'Add item';

  @override
  String get newSaleNoLines => 'Add at least one item';

  @override
  String get newSalePayment => 'Payment';

  @override
  String get newSaleCash => 'Cash';

  @override
  String get newSaleDebt => 'Deferred';

  @override
  String get newSaleDebtDetails => 'Deferred payment';

  @override
  String get newSalePaidNow => 'Paid now';

  @override
  String get newSaleRemaining => 'Left to pay';

  @override
  String get newSalePlate => 'Plate number';

  @override
  String get newSaleEarlierPlates => 'Customer\'s earlier plates';

  @override
  String get newSalePhone => 'Phone number';

  @override
  String get newSalePhoneHint => '01xxxxxxxxx';

  @override
  String get newSaleNoPhone => 'Without a phone the debt is hard to follow up';

  @override
  String newSaleListTotal(String amount) {
    return 'Items $amount before discount';
  }

  @override
  String newSaleSaving(String amount) {
    return 'You save $amount EGP';
  }

  @override
  String get newSaleSave => 'Save and issue invoice';

  @override
  String invoiceTitle(int number) {
    return 'Invoice $number';
  }

  @override
  String get invoicePreview => 'PDF preview · A5';

  @override
  String get invoiceShare => 'Share';

  @override
  String get invoiceDone => 'Done';

  @override
  String get invoiceNumber => 'Invoice no.';

  @override
  String get invoiceDate => 'Date';

  @override
  String get invoiceCustomer => 'Customer';

  @override
  String get invoicePrice => 'Price';

  @override
  String get invoicePaid => 'Paid';

  @override
  String get invoiceLoose => 'Loose';

  @override
  String get invoiceThanks => 'Thank you for your business';

  @override
  String get fieldAboveRemaining => 'More than the customer owes';

  @override
  String get debtsTotal => 'Total owed';

  @override
  String get debtsCustomers => 'Customers';

  @override
  String get debtsSearchHint => 'Search by name, phone or plate';

  @override
  String get debtsOrder => 'Highest debt first';

  @override
  String get debtsEmpty => 'No debts';

  @override
  String debtorSubtitle(String phone, String invoices) {
    return '$phone · $invoices';
  }

  @override
  String get noPhone => 'No phone';

  @override
  String get statementTitle => 'Statement';

  @override
  String get callCustomer => 'Call';

  @override
  String get whatsapp => 'WhatsApp';

  @override
  String whatsappStatement(String name, String shop, String amount) {
    return 'Hello $name, here is your statement at $shop. You owe $amount EGP';
  }

  @override
  String whatsappStatementSettled(String name, String shop) {
    return 'Hello $name, here is your statement at $shop. Your account is settled';
  }

  @override
  String whatsappInvoice(String name, int number, String shop, String total) {
    return 'Hello $name, here is your invoice $number from $shop. Total $total EGP';
  }

  @override
  String whatsappDebtInvoice(
    String name,
    int number,
    String shop,
    String total,
    String remaining,
  ) {
    return 'Hello $name, here is your invoice $number from $shop. Total $total EGP, and $remaining EGP remains';
  }

  @override
  String whatsappBalanceLine(String owed) {
    return 'Your total balance today: $owed EGP';
  }

  @override
  String whatsappNextChange(String date) {
    return 'Your next oil change is around $date. See you then';
  }

  @override
  String whatsappNextGearboxChange(String date) {
    return 'Your next gearbox oil change is around $date';
  }

  @override
  String get statementTotalInvoices => 'Invoices total';

  @override
  String get statementTotalPaid => 'Total paid';

  @override
  String get statementTotalRemaining => 'Total left to pay';

  @override
  String get whatsappSendTitle => 'What to send on WhatsApp?';

  @override
  String get whatsappSendOpen => 'Invoices still owed';

  @override
  String statementPlateTitle(String plate) {
    return 'Invoices for car $plate';
  }

  @override
  String get statementAllPlates => 'All';

  @override
  String whatsappStatementPlate(
    String name,
    String plate,
    String shop,
    String amount,
  ) {
    return 'Hello $name, these are the invoices for car $plate at $shop. Still owed on it: $amount EGP';
  }

  @override
  String whatsappInvoiceWithBalance(String owed) {
    return 'The invoice with their whole balance ($owed EGP)';
  }

  @override
  String get whatsappInvoiceOnly => 'The invoice only';

  @override
  String get invoiceAccountTotal => 'Your balance today';

  @override
  String get whatsappSendFull => 'Full statement';

  @override
  String get statementOwes => 'Owes';

  @override
  String openInvoiceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open invoices',
      one: '1 open invoice',
      zero: 'No open invoices',
    );
    return '$_temp0';
  }

  @override
  String lastPayment(String day) {
    return 'Last payment: $day';
  }

  @override
  String get recordPayment => 'Record payment';

  @override
  String get allocationRule =>
      'A payment goes to the oldest invoices first, or to one you choose';

  @override
  String get openInvoicesHeader => 'Open invoices';

  @override
  String plateLabel(String plate) {
    return 'Plate $plate';
  }

  @override
  String get invoiceRemaining => 'Due';

  @override
  String invoiceLatestPayment(String amount, String day) {
    return 'Paid $amount EGP · $day';
  }

  @override
  String get invoiceNoPayments => 'No payments yet';

  @override
  String get paidOffHeader => 'Paid-off invoices';

  @override
  String paidOffSubtitle(String date, String plate) {
    return '$date · $plate';
  }

  @override
  String get paymentsHeader => 'Payments';

  @override
  String paymentTitle(String amount, String day) {
    return '$amount EGP · $day';
  }

  @override
  String paymentAllocation(String amount, int number) {
    return '$amount to $number';
  }

  @override
  String paymentSingleAllocation(int number) {
    return 'To $number';
  }

  @override
  String get saleBadgePaidOff => 'Paid off';

  @override
  String recordPaymentSubtitle(String name, String amount) {
    return '$name · owes $amount EGP';
  }

  @override
  String payAll(String amount) {
    return 'All of it · $amount';
  }

  @override
  String get allocationHeader => 'Allocation · oldest first';

  @override
  String allocationSubtitle(String day, String amount) {
    return '$day · $amount due';
  }

  @override
  String get allocationCloses => 'Closes';

  @override
  String allocationLeft(String amount) {
    return '$amount EGP left';
  }

  @override
  String get owesAfterPayment => 'Owes after this payment';

  @override
  String get confirmPayment => 'Confirm payment';

  @override
  String collectionSaved(String amount) {
    return 'Payment of $amount EGP recorded';
  }

  @override
  String collectionSavedClosedOne(String amount, int number) {
    return 'Payment of $amount EGP recorded · invoice $number closed';
  }

  @override
  String collectionSavedClosedMany(String amount, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invoices',
      one: '1 invoice',
    );
    return 'Payment of $amount EGP recorded · $_temp0 closed';
  }

  @override
  String get homeDebts => 'Debts due';

  @override
  String homeDebtors(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count customers owe',
      one: '1 customer owes',
      zero: 'No debts',
    );
    return '$_temp0';
  }

  @override
  String get homeCustomers => 'Customers';

  @override
  String get homeThisMonth => 'This month';

  @override
  String get lowStockHeader => 'Running low';

  @override
  String get viewAll => 'View all';

  @override
  String get lowStockNegative => 'Negative';

  @override
  String lowStockMin(int threshold) {
    return 'Min $threshold';
  }

  @override
  String get lowStockFooter =>
      'Counted in sealed containers · “Negative” = recount';

  @override
  String get homeTopDebtors => 'Who owes the most';

  @override
  String get homeTodaySoFar => 'Today so far';

  @override
  String homeCashDebt(String cash, String debt) {
    return 'Cash $cash · Deferred $debt';
  }

  @override
  String get homeMonthVsLast => 'This month vs last';

  @override
  String homeLastMonth(String net) {
    return 'Last month $net';
  }

  @override
  String homeMonthUp(String amount) {
    return 'Up $amount';
  }

  @override
  String homeMonthDown(String amount) {
    return 'Down $amount';
  }

  @override
  String get homeMonthSame => 'Same as last month';

  @override
  String get settingsShop => 'Shop details';

  @override
  String settingsShopSubtitle(String name, String phone) {
    return '$name · $phone';
  }

  @override
  String get settingsOnInvoice => 'On invoices';

  @override
  String get settingsCurrency => 'Currency';

  @override
  String get settingsCurrencyValue => 'Egyptian pound · EGP';

  @override
  String get settingsMinSealed => 'Default low-stock threshold';

  @override
  String get settingsMinSealedHint => 'For new products · sealed containers';

  @override
  String get shopName => 'Shop name';

  @override
  String get shopPhone => 'Phone';

  @override
  String get shopAddress => 'Address';

  @override
  String get save => 'Save';

  @override
  String get shopSaved => 'Shop details saved';

  @override
  String get exportTitle => 'Export to Excel';

  @override
  String get exportStock => 'Stock';

  @override
  String get exportShortages => 'Shortages';

  @override
  String get exportProfits => 'Profits';

  @override
  String get exportDaily => 'Daily summary';

  @override
  String get exportProfitByInvoice => 'Profit by invoice';

  @override
  String get exportExpenses => 'Expenses';

  @override
  String get exportSalesProfit => 'Sales profit';

  @override
  String get exportNet => 'Net';

  @override
  String get exportTime => 'Time';

  @override
  String get exportInvoice => 'Invoice';

  @override
  String get exportSaleType => 'Type';

  @override
  String get exportSealed => 'Sealed';

  @override
  String get exportUnitPrice => 'Jerrycan/bottle price';

  @override
  String get profitsLoss => 'Loss';

  @override
  String get homeProfit => 'Today\'s net profit';

  @override
  String get homeLoss => 'Today\'s loss';

  @override
  String get periodDay => 'Day';

  @override
  String get periodWeek => 'Week';

  @override
  String get periodMonth => 'Month';

  @override
  String get thisWeek => 'This week';

  @override
  String weekOf(String date) {
    return 'Week of $date';
  }

  @override
  String periodRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get previousWeek => 'Previous week';

  @override
  String get nextWeek => 'Next week';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String profitsDayLine(String profit, String expenses) {
    return 'Sales profit $profit · Expenses $expenses';
  }

  @override
  String get backupTitle => 'Backup · Google Drive';

  @override
  String backupLast(String when) {
    return 'Last backup: $when';
  }

  @override
  String backupDayTime(String day, String time) {
    return '$day $time';
  }

  @override
  String get backupNever => 'No backup yet';

  @override
  String get backupRunning => 'Backing up…';

  @override
  String get backupRestoring => 'Restoring…';

  @override
  String get backupWaiting => 'Backs up when the internet is back';

  @override
  String get backupFailedLine => 'The last backup didn\'t go through';

  @override
  String get backupNote =>
      'Keeps the last 3 copies · resumes on its own when the internet is back';

  @override
  String get backupNow => 'Back up now';

  @override
  String get backupRestore => 'Restore a copy';

  @override
  String get backupDone => 'Backed up';

  @override
  String get backupRestored => 'Copy restored';

  @override
  String get backupChoose => 'Choose a copy';

  @override
  String get backupNoCopies => 'No copies on this Google account';

  @override
  String get restoreConfirmTitle => 'Restore this copy?';

  @override
  String get restoreConfirmBody =>
      'All the shop\'s data on this phone will be replaced with this copy\'s.';

  @override
  String get restorePendingWarning =>
      'This phone has changes that aren\'t backed up yet; they will be lost.';

  @override
  String get backupFoundTitle => 'This account already has copies';

  @override
  String backupFoundBody(String when) {
    return 'Last copy: $when. Backing up this phone replaces the old copies.';
  }

  @override
  String get backupThisPhone => 'Back up this phone';

  @override
  String backupPill(String when) {
    return 'Last backup $when';
  }

  @override
  String get backupPillOff => 'Turn on backup';

  @override
  String get backupPillFailed => 'Backup stopped';

  @override
  String get backupPillWaiting => 'Backup waiting';

  @override
  String get backupPillRunning => 'Backing up…';

  @override
  String get backupUnsaved => 'Some changes aren\'t backed up yet';

  @override
  String get networkError => 'No internet. Check the connection and try again.';

  @override
  String get googleAccountError =>
      'Couldn\'t reach the Google account. Try again.';

  @override
  String get backupIncompatible =>
      'This copy was made by another version of the app.';

  @override
  String get backupInvalid => 'This file isn\'t a valid copy.';

  @override
  String get barcode => 'Barcode';

  @override
  String get scanBarcode => 'Scan barcode';

  @override
  String get pickContact => 'Pick from contacts';

  @override
  String get scanHint => 'Point the camera at the barcode';

  @override
  String get torchOn => 'Turn on the flash';

  @override
  String get torchOff => 'Turn off the flash';

  @override
  String get cameraDenied => 'No camera access';

  @override
  String get cameraDeniedBody =>
      'Allow the app to use the camera in the phone\'s settings, or type the barcode';

  @override
  String get cameraUnavailable => 'The camera isn\'t working';

  @override
  String get scanTypeInstead => 'Type it instead';

  @override
  String get fieldBarcodeTaken => 'This barcode is on another product';

  @override
  String get fieldUnknownBarcode => 'No product has this barcode';

  @override
  String get fieldAddedRequired => 'Add a quantity first';

  @override
  String get restock => 'Restock';

  @override
  String get restockConfirm => 'Add to stock';

  @override
  String get restockSaved => 'Stock updated';

  @override
  String get restockArrived => 'What arrived';

  @override
  String get addedSealed => 'Quantity added';

  @override
  String get restockCostField => 'Supply price';

  @override
  String get restockCostHelper => 'This becomes the latest cost';

  @override
  String get afterRestock => 'After restock';

  @override
  String get restockNotFound => 'This product isn\'t here';

  @override
  String get editProductTitle => 'Edit product';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get changesSaved => 'Changes saved';

  @override
  String get editStoppedTitle => 'This product is stopped';

  @override
  String get editStoppedBody =>
      'Hidden from sales and low-stock — reactivate it to bring it back.';

  @override
  String get lockedByHistory => 'Can\'t change — tied to old invoices';

  @override
  String get stockEditHint => 'Stock changes via restock or recount';

  @override
  String get fieldDuplicateProduct =>
      'Another product has this brand, grade and size';

  @override
  String get recountTitle => 'Recount stock';

  @override
  String get recountActual => 'Actual count';

  @override
  String get recountHelp =>
      'Count what\'s on the shelf now and enter the right number — this corrects the recorded stock';

  @override
  String get recountCurrent => 'Now';

  @override
  String get afterRecount => 'After recount';

  @override
  String get recountNoChange => 'Same as recorded — nothing will change';

  @override
  String get recountSave => 'Save count';

  @override
  String get recountSaved => 'Stock corrected';

  @override
  String get recountConfirmTitle => 'That\'s a big difference';

  @override
  String recountConfirmBody(String from, String to) {
    return 'Recorded $from, counted $to — make sure you counted right before saving';
  }

  @override
  String get recountConfirmReview => 'Check again';

  @override
  String get productActions => 'Product actions';

  @override
  String get voidSaleTitle => 'Void invoice';

  @override
  String get voidSaleConfirm => 'Void the invoice';

  @override
  String get voidSaleKeep => 'Keep it';

  @override
  String get saleVoided => 'Invoice voided';

  @override
  String get voidedBadge => 'Voided';

  @override
  String get collectionVoidTitle => 'Void collection';

  @override
  String get collectionVoidConfirm => 'Void the collection';

  @override
  String get owesAfterVoid => 'Owed after voiding';

  @override
  String get reopenHeader => 'Invoices this collection had paid';

  @override
  String get invoiceReopens => 'Re-opens';

  @override
  String invoiceKeepsOwing(String amount) {
    return 'Owes $amount EGP';
  }

  @override
  String get collectionVoided => 'Collection voided';

  @override
  String get oldestFirstMode => 'Oldest first';

  @override
  String get chooseInvoiceMode => 'Choose invoice';

  @override
  String onInvoice(int number) {
    return 'On invoice $number';
  }

  @override
  String get invoiceClosed => 'This invoice can\'t take that amount';

  @override
  String voidSaleReopens(String invoices) {
    return 'Owed again: $invoices';
  }

  @override
  String get directedAllocationHeader => 'Split · on the chosen invoice';

  @override
  String get fieldAboveInvoiceRemaining => 'More than this invoice still owes';

  @override
  String get voidSaleStock => 'The items go back into stock.';

  @override
  String get voidSaleNoStock => 'Stock is not affected.';

  @override
  String get voidSaleDownPayment =>
      'The down-payment taken at the sale is voided.';

  @override
  String get voidSaleCollections => 'The collection paid on it is voided.';

  @override
  String get voidSaleMarked => 'The invoice stays in sales, marked voided.';

  @override
  String get goBack => 'Back';

  @override
  String get downPaymentNoVoidHint => 'Voided with its invoice';

  @override
  String get byPiece => 'Sold by the piece';

  @override
  String get byPieceHint =>
      'Like filters: one general name at an average price and cost';

  @override
  String get pieceIdentity => 'Average price and cost';

  @override
  String get saleModePiece => 'By the piece';

  @override
  String get averageCost => 'Average cost';

  @override
  String get averagePrice => 'Average price';

  @override
  String get pieceCount => 'Count';

  @override
  String get piecePrice => 'Piece price';

  @override
  String get saleLinePiece => 'Piece';

  @override
  String pricePiece(String price) {
    return 'piece $price';
  }

  @override
  String saleLineDiscountPiece(String amount) {
    return '$amount off each piece';
  }

  @override
  String stockPieces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pieces',
      one: '1 piece',
    );
    return '$_temp0';
  }

  @override
  String saleLinePieces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pieces',
      one: '1 piece',
    );
    return '$_temp0';
  }

  @override
  String get fieldDuplicateName => 'Another product has this name';

  @override
  String get fieldCostAbovePrice => 'Cost is higher than the selling price';

  @override
  String get fieldPriceBelowCost => 'Price is below cost';

  @override
  String fieldPriceBelowCostOf(String cost) {
    return 'Price is below cost — the cost is $cost EGP';
  }

  @override
  String get fieldDuplicateSupplier => 'A supplier has this name';

  @override
  String get fieldAboveTotal => 'More than the invoice total';

  @override
  String get fieldAboveOwed => 'More than we owe';

  @override
  String get openingDebt => 'Old debt';

  @override
  String get openingDebtTitle => 'Record an old debt';

  @override
  String get openingDebtSince => 'Owed since';

  @override
  String get openingDebtHint =>
      'It goes on the customer\'s debts and is not counted in sales or profits';

  @override
  String get openingDebtSaved => 'Old debt saved';

  @override
  String get voidOpeningDebt =>
      'The debt comes off the customer\'s account; it was never on the sales tab.';

  @override
  String get undo => 'Undo';

  @override
  String reminderMessageFirst(
    String name,
    String shop,
    String plate,
    String date,
  ) {
    return 'Hello $name, this is $shop. We last changed the oil of car $plate on $date; the next change is coming up. Visit us any time.';
  }

  @override
  String reminderMessageFirstNoPlate(String name, String shop, String date) {
    return 'Hello $name, this is $shop. We last changed your car\'s oil on $date; the next change is coming up. Visit us any time.';
  }

  @override
  String reminderMessageGearbox(
    String name,
    String shop,
    String plate,
    String date,
  ) {
    return 'Hello $name, this is $shop. We last changed the gearbox oil of car $plate on $date; the next gearbox oil change is coming up. Visit us any time.';
  }

  @override
  String reminderMessageGearboxNoPlate(String name, String shop, String date) {
    return 'Hello $name, this is $shop. We last changed your car\'s gearbox oil on $date; the next gearbox oil change is coming up. Visit us any time.';
  }

  @override
  String get reminderGearboxTag => 'Gearbox';

  @override
  String get reminderOwnOil => 'Customer\'s oil';

  @override
  String get reminderSwitch => 'Remind me about the oil change';

  @override
  String get reminderSwitchGearbox => 'Remind me to change the gearbox oil';

  @override
  String get reminderSpanTwoWeeks => '2 weeks';

  @override
  String reminderSpanMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String get reminderSpanYear => 'A year';

  @override
  String get reminderPickDay => 'Pick a day';

  @override
  String reminderDueLine(String date) {
    return 'Next oil change: around $date';
  }

  @override
  String get reminderNextTitle => 'Next oil change';

  @override
  String get reminderNextTitleGearbox => 'Next gearbox oil change';

  @override
  String reminderDueDay(String date) {
    return 'Around $date';
  }

  @override
  String get reminderNoPhone => 'Without a number we can\'t send a reminder';

  @override
  String get reminderNone => 'No reminder';

  @override
  String get reminderAdd => 'Add a reminder';

  @override
  String get reminderEdit => 'Edit';

  @override
  String get reminderSent => 'Sent';

  @override
  String get reminderSave => 'Save';

  @override
  String get reminderSheetTitle => 'Oil-change reminder';

  @override
  String get reminderSheetTitleGearbox => 'Gearbox-oil reminder';

  @override
  String get remindersTitle => 'Due for an oil change';

  @override
  String get remindersNoPhone => 'No phone number';

  @override
  String get reminderNotified => 'Notified';

  @override
  String get remindersEmpty => 'Nobody is due now';

  @override
  String get remindersEmptyHint =>
      'Anyone whose date is near will show up here';

  @override
  String get reminderAddPhone => 'Add number';

  @override
  String get reminderChange => 'Change the date';

  @override
  String get reminderRemove => 'Remove';

  @override
  String get reminderDueToday => 'Due today';

  @override
  String get reminderDueTomorrow => 'Due tomorrow';

  @override
  String reminderDueIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Due in $count days',
      one: 'Due in 1 day',
    );
    return '$_temp0';
  }

  @override
  String reminderOverdue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Overdue by $count days',
      one: 'Overdue by 1 day',
    );
    return '$_temp0';
  }

  @override
  String reminderOpened(String name) {
    return 'Opened WhatsApp for $name';
  }

  @override
  String reminderRemoved(String name) {
    return 'Removed the reminder for $name';
  }

  @override
  String get newReminder => 'New reminder';

  @override
  String get reminderKindEngine => 'Engine oil';

  @override
  String get reminderKindGearbox => 'Gearbox oil';

  @override
  String get newReminderChangedOn => 'Change day';

  @override
  String get newReminderSaved => 'Reminder saved';

  @override
  String get suppliersTooltip => 'Suppliers';

  @override
  String get suppliersTitle => 'Supplier accounts';

  @override
  String get newSupplier => 'New supplier';

  @override
  String get suppliersOwedCaption => 'We owe suppliers';

  @override
  String suppliersOwing(int owing, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      owing,
      locale: localeName,
      other: '$owing of $count suppliers still owed',
      one: '1 of $count suppliers still owed',
      zero: 'None of $count suppliers is owed',
    );
    return '$_temp0';
  }

  @override
  String get suppliersSorted => 'Most owed first';

  @override
  String supplierOwes(String amount) {
    return 'We owe $amount EGP';
  }

  @override
  String get supplierSettled => 'Settled';

  @override
  String get suppliersEmpty => 'No suppliers yet';

  @override
  String get suppliersEmptyMessage =>
      'Add each company you buy oil from on credit, record its invoices and payments, and see what is left for each.';

  @override
  String get suppliersEmptyAction => 'Add the first supplier';

  @override
  String get supplierName => 'Supplier name';

  @override
  String get supplierPhone => 'Phone';

  @override
  String get supplierOpeningHelper => 'If we owed this company before the app';

  @override
  String supplierSince(String day) {
    return 'Since $day';
  }

  @override
  String get saveSupplier => 'Save supplier';

  @override
  String get supplierNewInvoice => 'New invoice';

  @override
  String get supplierPay => 'Payment';

  @override
  String get supplierDayLabel => 'Day';

  @override
  String supplierToday(String day) {
    return 'Today, $day';
  }

  @override
  String get supplierInvoiceTotal => 'Invoice total';

  @override
  String get supplierPaidNow => 'Paid now';

  @override
  String get supplierPaidNowHelper => 'Leave 0 if you paid nothing';

  @override
  String supplierPayAll(String amount) {
    return 'All · $amount';
  }

  @override
  String get supplierInvoiceLeft => 'Left on this invoice';

  @override
  String get saveSupplierInvoice => 'Save invoice';

  @override
  String supplierPaymentSubtitle(String name, String amount) {
    return '$name · we owe $amount EGP';
  }

  @override
  String supplierInvoiceTitle(String day) {
    return '$day invoice';
  }

  @override
  String get supplierOpeningTitle => 'The old debt';

  @override
  String supplierAllocationRemaining(String amount) {
    return '$amount left';
  }

  @override
  String get supplierAfterPayment => 'Left after the payment';

  @override
  String get confirmSupplierPayment => 'Confirm payment';

  @override
  String supplierShareOn(String day) {
    return 'On the $day invoice';
  }

  @override
  String get supplierShareOnOpening => 'On the old debt';

  @override
  String supplierShareLine(String amount, String day) {
    return '$amount on the $day invoice';
  }

  @override
  String supplierShareLineOpening(String amount) {
    return '$amount on the old debt';
  }

  @override
  String supplierTotalOf(String total) {
    return 'Total $total EGP';
  }

  @override
  String supplierPaidOf(String paid, String total) {
    return 'Paid $paid of $total';
  }

  @override
  String voidSupplierInvoiceTitle(String day) {
    return 'Void the $day invoice';
  }

  @override
  String get voidSupplierInvoiceKept =>
      'The invoice leaves the account and is no longer owed; its payments stay in the payment history marked void.';

  @override
  String get voidSupplierOpeningTitle => 'Void the old debt';

  @override
  String voidSupplierPaidNow(String amount) {
    return 'What you paid with the invoice is voided: $amount EGP';
  }

  @override
  String voidSupplierPaymentWhole(String day, String amount) {
    return 'The $day payment is voided whole: $amount EGP';
  }

  @override
  String voidSupplierReopens(String day, String amount) {
    return 'The $day invoice is owed again: $amount EGP';
  }

  @override
  String voidSupplierReopensOpening(String amount) {
    return 'The old debt is owed again: $amount EGP';
  }

  @override
  String get supplierAfterVoid => 'Left after voiding';

  @override
  String get voidSupplierInvoice => 'Void invoice';

  @override
  String get voidSupplierPaymentTitle => 'Void payment';

  @override
  String get callSupplier => 'Call';

  @override
  String get supplierRemaining => 'We still owe';

  @override
  String supplierOpenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count open invoices',
      one: '1 open invoice',
      zero: 'No open invoices',
    );
    return '$_temp0';
  }

  @override
  String get supplierLeft => 'Left';

  @override
  String get supplierOldestFirst => 'A payment pays the oldest first';

  @override
  String get supplierWithInvoice => 'With the invoice';

  @override
  String get supplierWithInvoiceNote =>
      'A payment made with an invoice is voided with it';
}
