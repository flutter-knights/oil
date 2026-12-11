# Mobile reference: the real screens this feature touches

Paths are under `/Users/sameh/Documents/flutter_projects/oil/lib` (origin/main; the checkout is one commit behind, see contract.md). Light theme only, Cairo, Lucide, Arabic RTL, Latin digits, «ج.م» after money. Widgets named below exist in `core/widgets/`; use them, add none.

## Screens involved

### 01 Home (`features/home/view/home_view.dart`)
- A plain `Scaffold`, no app bar: `HomeHeader` (blue hero: shop name, today's date, backup pill `BackupStatusChip`) over a `SingleChildScrollView` (padding 16/12/16/16, `Column` spacing `s12`).
- Order today: two xl buttons in an `IntrinsicHeight` row («بيع جديد» filled, «تسجيل دفعة» tonal) → two large `MetricTile`s (debts in danger tone, customers this month) → `TopDebtorsCard` (only if debtors) → one `DividedList` of three `AppListTile`s (today so far, profit with a tap to `/profits`, month vs last month) → `LowStockCard` (only if some).
- Fit for a new card: a `DividedList` with `SectionHeader(title, badge: CustomBadge(count), trailing: CustomElevatedButton text compact «عرض الكل»)` and up to 3 `AppListTile`s, placed after the three-row list and before `LowStockCard` (the model is `home/view/widgets/low_stock_card.dart`; `top_debtors_card.dart` is the simpler one). Shown only when something is due. Its «عرض الكل» pushes a new route.
- `HomeCubit` watches 7 streams and waits for all (`home_cubit.dart`); do not add an 8th history-wide stream. A small separate cubit under its own `BlocProvider` in the home branch (`app/routes/app_router.dart`, branch `home`) loads on open and on `AppLifecycleListener.onResume`, as `HomeView` already does for `refreshDay`.
- Before image: `/Users/sameh/Documents/flutter_projects/oil-design-audit/docs/design-audit/home/home/before/figma.png` (older than #34's quick actions and tiles; trust the code order above).

### 02 Sales tab (`features/sales/view/sales_view.dart`)
- `AppScaffold` (title «المبيعات», actions: ghost «مصروف» and compact «بيع جديد»), `AppSearchBar`, `DayNavigator` (wraps `PeriodNavigator`), three `MetricTile`s, then `SaleTile` rows. A day list: **no entry for this feature belongs here**.

### 03 New sale (`features/sales/view/new_sale_view.dart`, cubit `new_sale_cubit.dart`)
- Order: customer `AppAutocompleteField` (name only, required), lines section (`SectionHeader` + `SaleLineCard`s, «إضافة صنف»), payment `SectionHeader` with a compact `CustomSegmentedControl` «كاش | آجل», then, **only for آجل**, a warning `CalloutPanel` «بيانات الآجل» holding paid-now, remaining, plate (`AppAutocompleteField` + `ChoiceChips` of earlier plates) and phone (`CustomTextInput` with `ContactPhoneButton`, hint «01xxxxxxxxx», warning text «من غير تليفون…» while empty). Footer `FormFooter`.
- **Cash shows no phone or plate**, and the cubit drops them for cash (`new_sale_cubit.dart:194-196`). The feature adds an optional panel on cash when the cart holds a qualifying engine oil: the same plate and phone widgets, reused, titled for the reminder. That implies cubit and `_customerId` changes (code, later), no schema change.

### 08 Invoice (`features/sales/view/invoice_view.dart`)
- `AppScaffold` title «فاتورة {id}», subtitle «معاينة»; app-bar `CustomIconButton`s: share (`AppIcons.share`, soft) and void (`AppIcons.delete`, soft, danger), both hidden when voided. Body: `PdfPreview` of an A5 PDF; when voided a `Padding(16)` + danger `CalloutPanel` sits above it in a `Column` with `Expanded(preview)`.
- Footer `FormFooter`: primary «واتساب» (`AppIcons.whatsapp`, success tone), secondary «تمام» (pops). It has a `caption` slot above the primary, aligned to its end.
- Fit for A: an info or neutral `CalloutPanel(title, icon, body)` above the preview, mirroring the voided one, only when the invoice qualifies and is live; and/or the footer `caption`. The PDF is untouched. Before image: `/Users/sameh/Documents/flutter_projects/oil-design-audit/docs/design-audit/sales/invoice/before/figma.png`.
- WhatsApp caption: `InvoiceText.whatsappMessage(ar, shopName)` in `features/sales/view/widgets/sale_text.dart` (origin/main: a four-way switch on `isDebt` x `owesOnOthers`, ARB keys `whatsappInvoice`, `whatsappDebtInvoice`, `whatsappInvoiceOwed`, `whatsappDebtInvoiceOwed`, in this voice: «أهلًا يا {name}، دي فاتورتك رقم {number} من {shop}. الإجمالي {total} ج.م، والباقي عليك … ج.م. وإجمالي اللي عليك لحد النهارده … ج.م»). New sentence goes after it. The chat look to copy: `/Users/sameh/Documents/flutter_projects/oil-design-audit/docs/design-audit/sales/invoice-whatsapp/final-whatsapp.html` (renders in `.../invoice-whatsapp/renders/`).

### 06 Debts and 07 Statement (`features/debts/view/`)
- 06: `AppScaffold` + `SectionCard` totals + `AppSearchBar` + `DividedList` of `DebtorTile` (name, `CustomBadge(noPhone)` «بدون تليفون», subtitle, danger `MoneyText`). Reuse the tile's shape for a due-list row.
- 07: has the WhatsApp precedent: a green «واتساب» control and `showStatementSendSheet` (`widgets/statement_send_sheet.dart`): `AppBottomSheet(title «تبعت إيه على واتساب؟», icon whatsapp, tone success)` over a `DividedList` of `AppListTile` choices. Model for a send sheet.

### Nav, routes, DI
- 5-tab shell (`app/widgets/main_nav_scaffold.dart`, `core/widgets/custom_bottom_nav_bar.dart`): home, sales, products, debts, settings. **No sixth tab.** Full-screen flows are top-level `GoRoute`s in `app/routes/app_router.dart` with a `…Path` constant in `app_routes.dart` (`/profits` takes no `extra`, `/invoice` an `int`); every page uses `_page(state, child)` (a `MaterialPage`). A new `/oil-reminders` fits the `/profits` pattern; `AppScaffold` gives it a back button.
- Settings is a card list (`settings_view.dart` `extraCards`): the place for nothing here (no setting is stored; schema v1).

## Kit widgets to reuse (one line each)
- `AppScaffold` title, subtitle, actions, body, bottomBar: the due-list screen.
- `DividedList` + `SectionHeader(title, badge, trailing)`: home card and list sections («قرّب», «معاده», «متأخر», «قديم»).
- `AppListTile(title, subtitle, meta, badge, trailing, onTap)`: a due row (name, plate and last change, due day); `meta` for the third line.
- `CustomBadge(text, tone, solid)`: «معاده» success or info, «متأخر» warning, «بدون تليفون» neutral, count badge.
- `CustomIconButton(style: soft, tone: success, tooltip)` with `AppIcons.whatsapp`: a row's send control, 48 x 48.
- `CustomElevatedButton(variant, size, icon, tone)`: «ابعت تذكير» (filled or tonal, success tone, `whatsapp` icon), «عرض الكل» (text compact).
- `AppBottomSheet` / `showAppBottomSheet`: per-row sheet (message preview, send, «لسه»/«فكّرني بعدين», «تراجع»).
- `CalloutPanel(tone, title, icon, body, child, actions)`: 08's estimate; 03's optional panel (tone warning or info).
- `ChoiceChips`, `CustomSegmentedControl(compact)`: filter on the list (الكل | قرّب | متأخر) and 03's plate chips.
- `AppSearchBar(hintText, onChanged)`: list search by name, plate or phone.
- `CustomTextInput(+ ContactPhoneButton)`, `AppAutocompleteField`: 03's phone and plate on cash.
- `MetricTile`, `CustomEmptyView(title, message, icon, action)`, `CustomErrorView`, `ScrollableCenter`: counts and the empty or error states.
- `CustomSnackBar.showError`: when no WhatsApp is installed (the existing `sendOnWhatsapp` falls back to the share sheet).
- `PeriodNavigator`: not needed.

## Icons this feature needs
Exist in `AppIcons` today (`lib/app/theme/app_icons.dart`): `whatsapp` (Font Awesome, `0xf232`), `phone` (e133), `contact` (e09c), `customers` (e1a4), `calendar` (e063), `warning` (e193), `success` (e226), `edit` (e1f9), `menu` (e0b7), `forward`/`back` (mirror), `search`, `close`, `add`, `empty`, `share`, `delete`.
Not in `AppIcons`, but in the vendored Lucide font (codepoints verified in `lucide_icons_flutter` 3.1.20; flag each as a new `AppIcons` entry): `droplet` e0b4 (oil), `car` e1d5 (plate), `calendar-clock` e304 (due date), `bell` e059 and `bell-ring` e224 (reminder), `history` e1f5 (last change), `clock` e087 (snooze), `message-circle` e116, `send` e152, `phone-off` e138 (no phone). In `_shared/icons.md` today: `droplet`, `calendar-days`, `clock`, `bell`, `message-circle`, `send`, `check`; `car`, `bell-ring`, `history`, `calendar-clock`, `phone-off` are **not** listed there (rendered by codepoint all the same, as the file's note says: verify in a render).

## Real strings to match in voice (from `lib/l10n/arb/app_ar.arb`)
«بيع جديد», «رقم اللوحة», «لوحات العميل اللي فاتت», «رقم التليفون», «من غير تليفون هيبقى صعب تتابع الدين», «بدون تليفون», «قرب يخلص», «عرض الكل», «واتساب», «تمام», «النهارده», «امبارح», «تبعت إيه على واتساب؟», «بيانات الآجل».

## Before images and prior art to look at
1. `/Users/sameh/Documents/flutter_projects/oil-design-audit/docs/design-audit/home/home/before/figma.png`
2. `/Users/sameh/Documents/flutter_projects/oil-design-audit/docs/design-audit/sales/invoice/before/figma.png`
3. `/Users/sameh/Documents/flutter_projects/oil-design-audit/docs/design-audit/sales/invoice-whatsapp/final-whatsapp.html` (the caption chat bubble; `renders/final-whatsapp--before.png`, `--cash.png`, `--one-debt.png`, `--after.png`)
4. `/Users/sameh/Documents/flutter_projects/oil-design-audit/docs/design-audit/home/home/variant-a.html` for the home card spacing.
5. `/Users/sameh/Documents/flutter_projects/oil-design-audit/docs/design-audit/sales/new-sale/before/` for 03's layout (a cash 03 has no «بيانات الآجل» panel; that state is code-only).

## Constraints that shape the UI
- The seller taps send inside WhatsApp; the app can mark only «فتحت واتساب» (no delivery, no read).
- A row that is not remindable has no send button, only the «بدون تليفون» badge.
- The text sent is Arabic always, names isolated, no km, month-level dates.
- Touch targets 48 x 48, text contrast AA, `EdgeInsetsDirectional`, children in logical order.
