# Screen inventory — oil

20 design units across 7 feature groups. Source of truth for every audit/variant task; machine copy in `_inventory.json`.

Before baseline: **Figma** (section `2067:2`, "option 6 · الأبسط") for the 10 designed frames; the later sheets (expense, payment, backup, export, shop, stop) are audited from code + the running app (Maestro). Light theme only.

## home

| id | AR | kind | route | figma | states | cubit(s) |
|---|---|---|---|---|---|---|
| `home/home` | محل الجنزوري للزيوت | screen | `/home` | 01 | loading, error, populated, empty, populated-scrolled | HomeCubit, SettingsCubit, BackupCubit |

### `home/home` — محل الجنزوري للزيوت (Home)
- **files:** `lib/features/home/view/home_view.dart`, `lib/features/home/view/widgets/home_header.dart`, `lib/features/home/view/widgets/low_stock_card.dart`, `lib/features/home/view/widgets/backup_status_chip.dart`
- **models:** Product (lib/features/products/model/product.dart), Statement (lib/features/debts/model/statement.dart)
- **key fields:** shopName String (SettingsCubit.state.settings.shopName, falls back to l10n.appTitle «محل الجنزوري للزيوت»); today DateTime shown via AppFormat.date in header; lastBackupAt DateTime? -> BackupStatusChip: same-day shows AppFormat.time, else relativeDay, wrapped in l10n.backupPill «آخر نسخة {when}»; chip hidden when null; debt Money (piasters) via MetricTile money, total outstanding = sum of Statement.remaining — label «الديون المستحقة»; debtors int -> pluralized caption l10n.homeDebtors, AppTone.danger when >0 else null; customers int this month -> MetricTile value, label «العملاء» / caption «الشهر ده»; lowStock List<Product>: per row product.sizedTitle (brand+grade+size via l10n.productAutoName), product.stockLine (sealed/loose count), minSealed int -> badge «الحد {threshold}», isNegative -> solid danger badge «بالسالب»; card header badge = products.length, footer «النقص بالجراكن المقفولة · «بالسالب» = راجع العدّ»
- **states:** loading, error, populated, empty, populated-scrolled
- **notes:** First shell tab, no data/model/tables of its own: HomeCubit composes ProductsRepository.watchAll (runningLow() lists low products, negatives first), DebtsRepository.watchDebtors (debt total + debtors count), SalesRepository.watchMonthCustomers. Blue primary header (HomeHeader) is always visible above the body; body switches on HomeState (HomeLoading->spinner, HomeError->CustomErrorView with retry=cubit.watch, HomeLoaded->two MetricTiles + optional LowStockCard). 'empty' = no debts (debtors==0 caption «مفيش ديون», no danger tone), zero customers, and lowStock empty so the card is omitted; the two metric tiles always render. BackupStatusChip variant: present only when BackupCubit.lastBackupAt != null. «عرض الكل» button on the low-stock card navigates via context.go to products tab (AppRoutes.productsPath); no sheets opened from here. refreshDay() on app resume re-reads today and rolls the customers watch to a new month. Arabic RTL, EGP money through MoneyText/MetricTile. Imports sibling features products, debts, sales (and reads app-scoped settings + backup); nothing imports home.

## products

| id | AR | kind | route | figma | states | cubit(s) |
|---|---|---|---|---|---|---|
| `products/products` | المنتجات | screen | `/products` | 04 | loading, error, empty, empty-no-results, populated, populated-scrolled, stopped-collapsed, stopped-expanded, negative-stock-row | ProductsCubit |
| `products/new-product` | منتج جديد | screen | `/new-product` | 05 | editing, validation, loading, error, saleMode-whole, saleMode-liter, saleMode-both, match-callout | NewProductCubit |
| `products/stop-product-sheet` | إيقاف المنتج؟ | sheet | `(sheet over /products)` | — | populated | ProductsCubit |

### `products/products` — المنتجات (Products)
- **files:** `lib/features/products/view/products_view.dart`, `lib/features/products/view/widgets/product_tile.dart`, `lib/features/products/view/widgets/stopped_products_section.dart`, `lib/features/products/view/widgets/product_text.dart`
- **models:** Product (model/product.dart)
- **key fields:** Product.title (name ?? auto brand+grade+size litres); saleModeBadge: SaleMode whole|liter|both → «جركن بس»/«لتر بس»/«جركن + لتر»; identity: brand · grade · litres (brand+grade via AppFormat.isolate for LTR); stockLine: sealedQty int as bottles/jerrycans (by countsBottles, sizeMl≤1000) · looseMl as litres; negative → «سالب …» + «راجع العدّ»; priceLine: wholePrice Money piasters (per bottle/jerrycan) · literPrice Money piasters (per litre); shown as whole pounds; stopped rows: stoppedAt dayMonth «اتوقف {date}»
- **states:** loading, error, empty, empty-no-results, populated, populated-scrolled, stopped-collapsed, stopped-expanded, negative-stock-row
- **notes:** Tab 1 of the 5-tab shell. Opened as a shell branch; ProductsCubit started by router with ..watch(). App-bar «منتج جديد» action and the empty-state CTA both push /new-product (the only two entries to 05). Tiles have NO tap/edit action — long-press on an active row opens the stop sheet (stop-product-sheet). Stopped section is a collapsible; each stopped row has a direct «تفعيل» reactivate button (no confirmation). Stop/reactivate have NO in-progress UI (buildWhen ignores write) — only a success/error CustomSnackBar. Empty-no-results (query set, both lists empty) shows «مفيش نتايج»; first-run empty shows «لسه مفيش منتجات» + CTA. countsBottles (sizeMl≤1000) switches stock/price units bottle↔jerrycan. Latin grade like 5W-30 wrapped in AppFormat.isolate inside RTL. Known copy mismatch: list is unit-aware (bottle/jerrycan) but new-product form labels hardcode jerrycan wording. Imports no sibling feature.

### `products/new-product` — منتج جديد (New product)
- **files:** `lib/features/products/view/new_product_view.dart`, `lib/features/products/view/widgets/product_text.dart`
- **models:** ProductDraft (model/product_draft.dart), Product (match, model/product.dart), SaleMode (model/sale_mode.dart)
- **key fields:** name: optional String, autoName hint «تلقائي: …» from brand+grade+size; brand: required String, autocomplete over existing brands; grade: required String, forced TextDirection.ltr; size: required decimal litres → sizeMl int (×1000); saleMode: SaleMode whole|liter|both segmented (default both) — decides visibility of wholePrice/literPrice/loose; cost: required whole pounds → Money.pounds (no piasters entry); wholePrice/literPrice: whole pounds → Money (shown per saleMode); sealed: required sealedQty int; loose: decimal litres → looseMl int; minSealed: int, seeded from SettingsRepository.defaultMinSealed; match: Product (stopped product with same brand|grade|sizeMl)
- **states:** editing, validation, loading, error, saleMode-whole, saleMode-liter, saleMode-both, match-callout
- **notes:** Root flow OVER the shell (no bottom nav); created by router with ..start(). Reached only from 04's app-bar action and empty-state CTA. start() has no loading state and silently swallows settings/getAll failures, so the form never errors on open. Validation = per-field errors map; «حفظ المنتج» footer shows a spinner in inProgress; failed save surfaces a CustomSnackBar and the form stays editable; saved/reactivated pop back to 04 with a snackbar. match-callout: a stopped product with identical brand/grade/size shows a warning CalloutPanel with «تفعيل المنتج» (reactivate instead of adding) and «لا، منتج جديد» (dismiss). Only products unit that imports a sibling: SettingsRepository. Copy mismatch: labels hardcode jerrycan wording — saleModeWhole «جركن بس», wholePrice «سعر الجركن», sealedQty «جراكن مقفولة» — while the list switches bottle/jerrycan by size.

### `products/stop-product-sheet` — إيقاف المنتج؟ (Stop product confirmation)
- **files:** `lib/features/products/view/widgets/stop_product_sheet.dart`, `lib/features/products/view/widgets/product_text.dart`
- **models:** Product (model/product.dart)
- **key fields:** title: «إيقاف المنتج؟» (stopProductTitle); subtitle: product.title (name ?? auto brand+grade+size); body: «هيتخفى من البيع والنقص، وتاريخه محفوظ.» (stopProductBody); primary «إيقاف» (stopProduct) / secondary «إلغاء» (cancel), warning tone + warning icon
- **states:** populated
- **notes:** showModalBottomSheet via showAppBottomSheet, opened by long-press on an active product row on 04. Stateless — has no cubit of its own; returns bool?. On «إيقاف» (true) the caller (_ProductsList) calls ProductsCubit.stop(id); success/failure then shows as a snackbar on 04 after the sheet closes. Single confirmation state only.

## sales

| id | AR | kind | route | figma | states | cubit(s) |
|---|---|---|---|---|---|---|
| `sales/sales` | المبيعات | screen | `/sales` | 02 | loading, populated, empty, error, populated-scrolled | SalesCubit |
| `sales/new-sale` | بيع جديد | screen | `/new-sale` | 03 | loading, error, editing, validation, inProgress, saved, confirmShortage | NewSaleCubit |
| `sales/sale-line-sheet` | إضافة صنف | sheet | `(sheet over /new-sale)` | — | editing, populated, validation | SaleLineCubit |
| `sales/stock-shortage-sheet` | المخزون مش كفاية | sheet | `(sheet over /new-sale)` | 03c | populated |  |
| `sales/expense-sheet` | مصروف جديد | sheet | `(sheet over /sales)` | — | editing, populated, validation, inProgress, saved, deleted, error | ExpenseCubit |
| `sales/invoice` | فاتورة {number} | screen | `/invoice` | 08 | loading, error, populated | InvoiceCubit |

### `sales/sales` — المبيعات (Sales (day view))
- **files:** `lib/features/sales/view/sales_view.dart`, `lib/features/sales/view/widgets/sale_tile.dart`, `lib/features/sales/view/widgets/expense_tile.dart`, `lib/features/sales/view/widgets/day_navigator.dart`, `lib/features/sales/view/widgets/sale_text.dart`
- **models:** SaleSummary (model/sale_summary.dart), Expense (model/expense.dart)
- **key fields:** SaleSummary.customerName String; SaleSummary.total Money (piasters); SaleSummary.isDebt bool; paid Money; remaining Money; SaleSummary.plate String?; lineCount int; createdAt DateTime; row badge: cash/debt/partial/paidOff (sale_text SaleBadge); day metrics: dayTotal Money, expensesTotal Money, debtCount int (invoiceCount plural); Expense.amount Money, title String?, spentAt DateTime
- **states:** loading, populated, empty, error, populated-scrolled
- **notes:** Shell tab (5-tab StatefulShellRoute). Top: AppSearchBar (name/invoice no./plate) + DayNavigator (prev/next day, next disabled when day==today), 3 MetricTiles. Lists invoices then expenses sections. «بيع جديد» action pushes /new-sale; «مصروف» action opens expense-sheet (02b). Tapping a sale row pushes /invoice with sale.id in extra; tapping an expense row re-opens expense-sheet to edit. refreshDay() on app resume. Two empties: noSalesOnDay (empty day) and noResults (search miss). Currency ج.م, Money in integer piasters, RTL Arabic.

### `sales/new-sale` — بيع جديد (New Sale)
- **files:** `lib/features/sales/view/new_sale_view.dart`, `lib/features/sales/view/widgets/sale_line_card.dart`, `lib/features/sales/view/widgets/deferred_remainder_field.dart`, `lib/features/sales/view/widgets/struck_price.dart`, `lib/features/sales/view/widgets/sale_text.dart`
- **models:** SaleLine (model/sale_line.dart), Customer (model/customer.dart), Shortage (model/stock.dart), Product (products/model/product.dart)
- **key fields:** customer name autocomplete over Customer.name (SaleField.customerName, required); lines: SaleLine.product.sizedTitle (brand+grade+size), quantityText, listPrice/unitPrice Money, discount Money, total Money; per-line Shortage note; payment mode SaleMode cash|deferred via segmented control (state.isDebt); deferred block: paidNow Money (SaleField.paidNow), remaining Money (computed), plate String (required), phone String (optional, LTR ascii digits); footer: total Money, listTotal Money, saving Money
- **states:** loading, error, editing, validation, inProgress, saved, confirmShortage
- **notes:** Three SectionCards (customer / lines / payment). Pushed from Sales «بيع جديد». AppScaffold Cancel action pops. On save: pushReplacement to /invoice with savedId in extra. «إضافة صنف» opens sale-line-sheet (03b); a stock shortage opens stock-shortage-sheet (03c) then confirmShortage/cancelShortage. Field errors (customerName, plate, paidNow, lines) are validation. NewSaleStatus.loadFailed is the error screen, loading is spinner. Imports Products (Product, ProductsRepository, ProductText). Money piasters, phone forced LTR.

### `sales/sale-line-sheet` — إضافة صنف (Add / Edit Sale Line)
- **files:** `lib/features/sales/view/widgets/sale_line_sheet.dart`, `lib/features/sales/view/widgets/struck_price.dart`
- **models:** SaleLine (model/sale_line.dart), Product (products/model/product.dart), LineUnit (model/line_unit.dart)
- **key fields:** product picker autocomplete: Product.sizedTitle (brand+grade+size); availability helper: StockLevel (sealedQty int, looseMl int) via product.stockLine; unit LineUnit whole|liter (segmented; whole label = bottle/jerrycan from product.countsBottles) — shown only when saleMode==both; quantity: QuantityStepper count int (min 1); price Money (bottle/whole price or liter price per unit, required); listPrice Money (struck) + discount Money badge; line total Money; saving Money
- **states:** editing, populated, validation
- **notes:** showModalBottomSheet (showAppBottomSheet) opened from new-sale add/edit line. Title إضافة صنف (add) vs تعديل الصنف (edit). Returns SaleLineResult: LineSaved(line) or LineRemoved (delete only in edit mode). Validation on SaleLineField.product and .price. Imports Products (Product, ProductText). Money piasters, currency ج.م.

### `sales/stock-shortage-sheet` — المخزون مش كفاية (Stock Shortage confirm)
- **files:** `lib/features/sales/view/widgets/stock_shortage_sheet.dart`, `lib/features/sales/view/widgets/sale_text.dart`
- **models:** Shortage (model/stock.dart), SaleLine (model/sale_line.dart)
- **key fields:** subtitle: Shortage.line.product.sizedTitle; Shortage.requested int (shortageAmount formatted); Shortage.available int; Shortage.after int (negative, danger tone)
- **states:** populated
- **notes:** Stateless confirmation showModalBottomSheet (no cubit), danger tone + warning icon. Three filled/tinted MetricTiles (requested/available/after) + body copy. Returns bool?: true = «أضِف برضه» (add anyway), false = «عدّل الكمية» (edit quantity). Opened by NewSaleView when NewSaleStatus.confirmShortage; on false it re-opens sale-line-sheet. Imports Products (ProductText).

### `sales/expense-sheet` — مصروف جديد (New / Edit Expense)
- **files:** `lib/features/sales/view/widgets/expense_sheet.dart`
- **models:** Expense (model/expense.dart)
- **key fields:** amount Money (ExpenseField.amount, required, emphasized, ج.م suffix); title String? (optional, 'مصروف' when blank); titles List<String> suggestions (ChoiceChips, used-before); day DateTime (subtitle: records onto displayed day)
- **states:** editing, populated, validation, inProgress, saved, deleted, error
- **notes:** showModalBottomSheet (showAppBottomSheet) opened from Sales «مصروف» action (new) and by tapping an expense row (edit). Title مصروف جديد vs تعديل المصروف. Returns ExpenseOutcome saved/deleted; parent shows success snackbar. Delete button only in edit mode. Validation on amount. Money piasters.

### `sales/invoice` — فاتورة {number} (Invoice preview)
- **files:** `lib/features/sales/view/invoice_view.dart`, `lib/features/sales/view/invoice/invoice_pdf.dart`, `lib/features/sales/view/invoice/invoice_text.dart`, `lib/features/sales/view/invoice/pdf_text.dart`
- **models:** Invoice + InvoiceLine (model/invoice.dart)
- **key fields:** Invoice.id int (title فاتورة {id}); createdAt DateTime; customerName String; plate String?; isDebt bool; total Money, paid Money, remaining Money (piasters); InvoiceLine: brand/grade String, sizeMl int, unit LineUnit, qty int, unitPrice Money, total Money; PDF header: shop name/phone/address from SettingsCubit
- **states:** loading, error, populated
- **notes:** Route /invoice with sale id in `extra`. Opened from Sales rows and via pushReplacement after save on 03. PDF layout (buildInvoicePdf, A5, always Arabic, shop header, Inseparable rows, multi-page overflow) is FIXED CODE — only the screen chrome is in design scope: AppScaffold title/subtitle (معاينة PDF · A5), PdfPreview body, and FormFooter print/share buttons (printing package). Reads app-scoped SettingsCubit for shop details.

## debts

| id | AR | kind | route | figma | states | cubit(s) |
|---|---|---|---|---|---|---|
| `debts/debts` | المديونيات | screen | `/debts` | 06 | loading, error, empty, populated, empty | DebtsCubit |
| `debts/statement` | كشف حساب | screen | `/customer-statement` | 07 | loading, error, populated | StatementCubit |
| `debts/collection-sheet` | تسجيل دفعة | sheet | `(sheet over /customer-statement)` | — | populated, validation, loading, error | CollectionCubit |

### `debts/debts` — المديونيات (Debts)
- **files:** `lib/features/debts/view/debts_view.dart`, `lib/features/debts/view/widgets/debtor_tile.dart`, `lib/features/debts/view/widgets/debt_text.dart`
- **models:** Statement (model/statement.dart), DebtInvoice (model/debt_invoice.dart), Customer (sales/model/customer.dart, imported)
- **key fields:** DebtsLoaded.total: Money piasters (grand total owed, AppTone.danger, MoneySize.xl); DebtsLoaded.count: int (customer count, bold28); per debtor DebtorTile.title = Statement.customer.name (String); customer.phone: String? -> 'بدون تليفون' neutral badge when null; Statement.remaining: Money piasters (sum of open.remaining, danger, MoneySize.sm); debtorSubtitle: phone (AppFormat.isolate) + invoiceCount(open.length)
- **states:** loading, error, empty, populated, empty
- **notes:** Debts tab inside the 5-tab StatefulShellRoute. Header SectionCard shows total + customer count. AppSearchBar filters by name/phone/plate via DebtsCubit.search -> 'matches'; when matches empty but debtors exist it shows a 'مفيش نتايج' no-results CustomEmptyView (distinct from the whole-feature 'مفيش ديون' empty). Tapping a DebtorTile does context.push(/customer-statement, extra: customer.id). Imports Sales' Customer; Sales never imports Debts. RTL; phone isolated via AppFormat.isolate; Money rendered danger-toned.

### `debts/statement` — كشف حساب (Customer statement)
- **files:** `lib/features/debts/view/statement_view.dart`, `lib/features/debts/view/widgets/deferred_invoice_card.dart`, `lib/features/debts/view/widgets/debt_text.dart`
- **models:** Statement (model/statement.dart), DebtInvoice (model/debt_invoice.dart), Payment (model/payment.dart), Allocation (model/allocation.dart), Customer (sales/model/customer.dart)
- **key fields:** AppBar title = customer.name (fallback 'كشف حساب'), subtitle = customer.phone (AppFormat.isolate); Statement.remaining: Money piasters (المتبقي عليه, danger, MoneySize.xxl); openInvoiceCount(statement.open.length): int plural; lastPaymentText: relativeDay of statement.lastPaymentAt (نهارده/امبارح/date); open -> DeferredInvoiceCard: invoiceTitle(id int), createdAt (dayMonthYear), plate (String badge), total/paid/remaining (Money, success/danger MetricTiles), progress = paid.piasters/total.piasters (double), footer = latest LatestAllocation (amount Money + relativeDay); paidOff -> AppListTile: invoiceTitle, paidOffSubtitle (date+plate), 'خالصة' success badge; payments -> AppListTile: payment.title (amount Money + relativeDay), allocationsLine (per-sale split)
- **states:** loading, error, populated
- **notes:** Pushed from /debts (06) with customer id in extra; StatementCubit watches the id via one join. No empty/validation state class; open/paidOff/payments sections render only when non-empty. 'اتصال' action dials tel: via launchExternalUri (url_launcher). 'تسجيل دفعة' button shows only when remaining.piasters>0 and opens the collection sheet (07b); on return shows a success snackbar. Allocation-rule hint shows when open.length>1. Tapping any invoice does context.push(/invoice, extra: id) into Sales' invoice. Imports Sales' Customer. RTL; phone/plate isolated; Money in piasters.

### `debts/collection-sheet` — تسجيل دفعة (Record payment)
- **files:** `lib/features/debts/view/widgets/collection_sheet.dart`, `lib/features/debts/view/widgets/payment_allocation_preview.dart`, `lib/features/debts/view/widgets/debt_text.dart`
- **models:** CollectionState (view_model/collection_state.dart), Statement (model/statement.dart), DebtInvoice (model/debt_invoice.dart), Allocation (model/allocation.dart)
- **key fields:** amount: String typed (whole pounds, no decimal) -> Money.pounds via DigitsInputFormatter; suffix 'ج.م'; subtitle recordSubtitle: customer.name + remaining (Money); preset ChoiceChips: payAll(remaining) + Money.pounds(500)/1000 when < remaining; PaymentAllocationPreview per open invoice: allocate() amount (Money, success) + either 'هتتقفل' closes badge or allocationLeft remaining (Money); after: Money piasters = remaining - value (owesAfterPayment, danger SummaryRow); returns CollectionOutcome = (Money amount, List<int> closed)
- **states:** populated, validation, loading, error
- **notes:** showModalBottomSheet via showAppBottomSheet<CollectionOutcome>; opened by the 'تسجيل دفعة' button on the statement (07). CollectionCubit.start(statement) seeds it; auto-allocates oldest-first (allocate() in model/allocation.dart). Validation (FieldError.required / invalidNumber / aboveRemaining) shows as the input errorText, not a snackbar; inProgress disables inputs (isBusy); on saved it pops the outcome (statement shows success snackbar); on failed it shows an error snackbar. Allocation preview + after-balance appear only once a valid value is typed. RTL; Money in piasters; amounts via AppFormat.money.

## settings

| id | AR | kind | route | figma | states | cubit(s) |
|---|---|---|---|---|---|---|
| `settings/settings` | الإعدادات | screen | `/settings` | 09 | loading (SettingsLoading), populated (SettingsLoaded), error (SettingsError, with retry→cubit.watch), populated-scrolled (ListView) | SettingsCubit, LocaleCubit, ShopCubit |
| `settings/shop-sheet` | بيانات المحل | sheet | `(sheet over /settings)` | — | populated (editing, seeded from current ShopSettings), validation (name required → FieldError on the name field), loading (inProgress / isBusy disables footer), saved (pops true → success snackbar on parent), error (failed → error snackbar) | ShopCubit |

### `settings/settings` — الإعدادات (Settings)
- **files:** `lib/features/settings/view/settings_view.dart`
- **models:** ShopSettings (lib/features/settings/model/shop_settings.dart)
- **key fields:** ShopSettings.shopName String — shop card title/subtitle; ShopSettings.shopPhone String? — shown with name in subtitle «{name} · {phone}» via settingsShopSubtitle, AppFormat.isolate() bidi-wrapped; ShopSettings.shopAddress String? — not shown on screen, only edited in sheet; ShopSettings.defaultMinSealed int — QuantityStepper, max 99 (SettingsCubit.maxDefaultMinSealed), every step saves; language Locale ar|en — CustomSegmentedControl on LocaleCubit; currency read-only — settingsCurrencyValue «جنيه مصري · ج.م»
- **states:** loading (SettingsLoading), populated (SettingsLoaded), error (SettingsError, with retry→cubit.watch), populated-scrolled (ListView)
- **notes:** Settings tab, 5th branch of the StatefulShellRoute. AppScaffold titled «الإعدادات» (navSettings). Shop card carries a «على الفاتورة» info badge and taps to open the shop sheet (showShopSheet); on save shows success snackbar «اتحفظت بيانات المحل». A failed threshold write surfaces via BlocListener as an error snackbar (write transitions), not a visible error state. SettingsView(extraCards:) renders cards after the preferences card — the router fills these with backup's then export's card (not in this feature). Debug-only gallery row appears under kDebugMode → pushes /gallery. SettingsCubit, LocaleCubit and SettingsCubit are app-scoped lazy singletons provided in OilApp; this feature imports no other feature (backup/export cards injected by router).

### `settings/shop-sheet` — بيانات المحل (Shop details)
- **files:** `lib/features/settings/view/widgets/shop_sheet.dart`
- **models:** ShopSettings (lib/features/settings/model/shop_settings.dart)
- **key fields:** name String required — CustomTextInput «اسم المحل», FieldError.required on empty; phone String? optional — CustomTextInput «التليفون», TextDirection.ltr, DigitsInputFormatter.asciiDigits, phone keyboard; address String? optional — CustomTextInput «العنوان»
- **states:** populated (editing, seeded from current ShopSettings), validation (name required → FieldError on the name field), loading (inProgress / isBusy disables footer), saved (pops true → success snackbar on parent), error (failed → error snackbar)
- **notes:** showModalBottomSheet via showAppBottomSheet, opened from the shop card on /settings. AppBottomSheet titled «بيانات المحل» (settingsShop) with FormFooter primary «حفظ». ShopCubit.submit() trims name/phone/address and saves cleared phone/address as null. Phone field is forced LTR with ASCII digits. On ShopStatus.saved it Navigator.pop(true); parent shows «اتحفظت بيانات المحل». ShopCubit is a registerFactory, created fresh per sheet and seeded via ..start(settings).

## backup

| id | AR | kind | route | figma | states | cubit(s) |
|---|---|---|---|---|---|---|
| `backup/backup-card` | النسخ الاحتياطي · Google Drive | card | `(card in /settings)` | — | populated, linked, unlinked, loading, error | BackupCubit |
| `backup/backup-copies-sheet` | اختار نسخة | sheet | `(sheet over /settings)` | — | populated | BackupCubit |
| `backup/restore-confirm-sheet` | ترجّع النسخة دي؟ | sheet | `(sheet over /settings)` | — | populated | BackupCubit |
| `backup/found-copies-sheet` | في نسخ على الحساب ده | sheet | `(sheet over /settings)` | — | populated | BackupCubit |

### `backup/backup-card` — النسخ الاحتياطي · Google Drive (Backup card (Google Drive))
- **files:** `lib/features/backup/view/widgets/backup_card.dart`, `lib/features/backup/view/widgets/backup_text.dart`
- **models:** BackupState (view_model/backup_state.dart), BackupCopy (model/backup_copy.dart)
- **key fields:** title backupTitle «النسخ الاحتياطي · Google Drive»; note backupNote «بيحتفظ بآخر 3 نسخ · بيكمل لوحده أول ما النت يرجع»; status line: backupLast(when)/backupNever/backupRunning/backupRestoring/backupWaiting/backupFailedLine with tone color (success/warning/danger/onSurfaceVariant); line derived from BackupState.lastBackupAt (DateTime?) via backupWhen = backupDayTime(relativeDay, AppFormat.time); BackupState.linked bool, pending bool, health BackupHealth{ok,offline,failed}; two buttons: backupNow «نسخ دلوقتي» (tonal/info), backupRestore «استرجاع نسخة» (ghost); each shows isLoading spinner during its phase; disabled when state.isBusy; BackupStatus enum {idle,checking,backingUp,autoBackingUp,listing,found,choosing,restoring,backedUp,restored,failed}
- **states:** populated, linked, unlinked, loading, error
- **notes:** Lives inside SettingsView.extraCards (router's settings branch), first extra card before export's. Reads the app-scoped BackupCubit (provided in OilApp). BlocListener shows success/error snackbars (backupDone, backupRestored, failure.localized) and drives the three sheets: 'backupNow' when unlinked with existing copies opens found-copies-sheet; 'استرجاع نسخة' opens backup-copies-sheet then restore-confirm-sheet. Loading states: _backUpRuns={checking,found,backingUp} spins the backup button, _restoreRuns={listing,choosing,restoring} spins the restore button. Buttons reflow Row->Column at narrow width (LayoutBuilder measuring widest word). RTL Arabic; no currency. Imports no other feature.

### `backup/backup-copies-sheet` — اختار نسخة (Choose a copy sheet)
- **files:** `lib/features/backup/view/widgets/backup_copies_sheet.dart`, `lib/features/backup/view/widgets/backup_text.dart`
- **models:** BackupCopy (model/backup_copy.dart)
- **key fields:** title backupChoose «اختار نسخة»; list row per copy: title = backupWhen(copy.createdAt) i.e. backupDayTime(relativeDay, AppFormat.time) e.g. «النهارده 3:40 م»; BackupCopy.createdAt DateTime (shown), id String + size int (held, not shown); tapping a row pops that BackupCopy
- **states:** populated
- **notes:** showModalBottomSheet via showAppBottomSheet<BackupCopy>, restore icon. Opened from BackupCard restore button once BackupStatus.choosing is reached and copies are non-empty (empty copies shows backupNoCopies snackbar instead, no sheet). Returns the chosen copy which then opens restore-confirm-sheet; dismiss cancels restore. Lists at most keptCopies (3) copies newest-first. RTL Arabic; no currency.

### `backup/restore-confirm-sheet` — ترجّع النسخة دي؟ (Confirm restore sheet)
- **files:** `lib/features/backup/view/widgets/restore_confirm_sheet.dart`, `lib/features/backup/view/widgets/backup_text.dart`
- **models:** BackupCopy (model/backup_copy.dart)
- **key fields:** title restoreConfirmTitle «ترجّع النسخة دي؟»; subtitle = backupWhen(copy.createdAt) (the copy's day + time); body restoreConfirmBody «كل بيانات المحل اللي على الموبايل ده هتتمسح وتتبدّل ببيانات النسخة دي.»; conditional restorePendingWarning «في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.» (danger color) shown only when pending==true; footer: primary backupRestore «استرجاع نسخة» -> pop(true), secondary cancel «إلغاء» -> pop(false)
- **states:** populated
- **notes:** showModalBottomSheet via showAppBottomSheet<bool>, warning icon + AppTone.warning. Destructive confirmation opened after a copy is chosen in backup-copies-sheet; takes copy + today + pending (BackupState.pending). pop(true) calls cubit.restore(copy); anything else cancels. RTL Arabic; no currency.

### `backup/found-copies-sheet` — في نسخ على الحساب ده (Existing copies found sheet)
- **files:** `lib/features/backup/view/widgets/found_copies_sheet.dart`, `lib/features/backup/view/widgets/backup_text.dart`
- **models:** BackupCopy (model/backup_copy.dart)
- **key fields:** title backupFoundTitle «في نسخ على الحساب ده»; body backupFoundBody(when) «آخر نسخة: {when}. لو نسخت الموبايل ده، نسخه هتاخد مكان القديمة.» where when = backupWhen(latest.createdAt); latest BackupCopy.createdAt DateTime (shown in body); footer: primary backupRestore «استرجاع نسخة» -> pop(true), secondary backupThisPhone «نسخ الموبايل ده» -> pop(false)
- **states:** populated
- **notes:** showModalBottomSheet via showAppBottomSheet<bool>, backup icon + AppTone.info. A new-install first-backup question: opened from BackupCard when an unlinked phone taps 'نسخ دلوقتي' and copies already exist on the Drive account (BackupStatus.found). pop(true)=restoreInstead (goes to choosing->copies sheet), pop(false)=backUpOver (upload, replacing), dismiss(null)=cancelRestore. Shows only the newest copy (state.copies.first). RTL Arabic; no currency.

## export

| id | AR | kind | route | figma | states | cubit(s) |
|---|---|---|---|---|---|---|
| `export/export-card` | تصدير Excel | card | `(card in /settings)` | — | populated, ready, disabled, loading, error | ExportCubit |

### `export/export-card` — تصدير Excel (Excel export)
- **files:** `lib/features/export/view/widgets/export_card.dart`, `lib/features/export/view/widgets/export_text.dart`
- **models:** ExportData (sealed: StockExport, ShortagesExport, CustomersExport, SalesExport, ProfitsExport) — model/export_data.dart, ExportSale — model/export_sale.dart, DayProfit — model/day_profit.dart, ExportKind — model/export_kind.dart
- **key fields:** SectionHeader title: exportTitle «تصدير Excel»; 5 tonal success buttons (AppTone.success, ButtonVariant.tonal, ButtonSize.compact, AppIcons.spreadsheet), labels via ExportKind.label(): المخزون/النواقص/العملاء/المبيعات/الأرباح; active button shows isLoading spinner when state.kind==kind && isBusy; no data rendered on screen — the ExportData models (Product stock/shortages, Statement customers, ExportSale, DayProfit, Money piasters) only feed the generated .xlsx, never drawn in the card
- **states:** populated, ready, disabled, loading, error
- **notes:** Lives inside the Settings screen (/settings), injected by the router's settings branch after backup's card via SettingsView(extraCards:); export imports no other feature's views. Buttons are laid out by a Wrap that computes 1-3 columns from available width (TextPainter measures widest label). Tapping a button calls ExportCubit.export(kind): status idle(ready, buttons enabled) → inProgress(loading spinner, isBusy disables ALL buttons) → ready(still disabled while BlocListener builds the .xlsx via exportFile() always in Arabic — lookupAppLocalizations(Locale('ar')) — and shares it through SharePlus) → done()(back to idle). On failure → CustomSnackBar.showError with failure.localized(l10n) or genericError. ready keeps all five buttons disabled until the OS share sheet returns (cubit.done()). «المخزون/النواقص/العملاء» snapshot today; «المبيعات/الأرباح» cover the current calendar month only (no period picker). File building (xlsx_writer/export_sheets) is fixed code, always Arabic/RTL; the card chrome is the only UI in scope. Money is integer piasters.
