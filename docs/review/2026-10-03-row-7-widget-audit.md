# Row 7 widget audit

**Date:** 2026-10-03
**Source:** `row7-combined-simplest-debt-unit-price.pdf` — "الصف 7 · الأبسط + الآجل + سعر الصنف",
4 pages: frames 01–09 and 02b, 03b, 03c, 07b, 07c, the profits file (12), the data model (10) and
the screen map (11).
**Question:** does the final design need shared widgets the kit does not have?

## Method

Six readers took the frames by feature and classified 173 elements against the kit's source, not
its catalogue. A merge grouped what nothing covers by feature count (`widgets.md`'s admission
rule: two or more features; 03/03b/03c are one feature, 06/07/07b/07c are one). Each new-widget
candidate faced three sceptics (an existing widget covers it / it is not the same thing in two
features / it is not worth a widget); each API gap faced one sceptic reading the source.

## Added to the kit

| Change | Frames | Why |
|---|---|---|
| **ChoiceChips\<T\>** (new) | 02b, 07b | Quick-fill pills under a field: expense presets (sales) and payment amounts (debts). Same pill, colours and behaviour in both; 3/3 sceptics failed |
| **SummaryRow** (new) | 03b, 07b | A tinted label-and-amount row above a sheet's button: item total (sales), balance after the payment (debts). 3/3 failed |
| **FieldLabel** (new) | 03b, 05 | The field label row above a segmented control or stepper. Lifted out of `CustomTextInput`, which now uses it. 2/3 failed |
| `DividedList(header:)` | 01, 04 | A header row with no divider under it; today a header child gets one |
| `AppListTile(badge:)` | 02, 04 | A badge at the end of the title line (payment type, sale mode) |
| `SectionHeader` wraps a trailing control | 03 | `widgets.md`'s Wrap rule; "طريقة الدفع" truncated beside the كاش/آجل control at large text |
| `CustomIconButton` disabled colours | 02, 03b, 09 | A disabled soft or neutral tile lost its fill; `QuantityStepper` hits it at its bounds |
| `AppAutocompleteField` forwards `prefix`, `suffix`, `helper` | 03, 03b | Customer icon, product search icon, clear button and stock helper; `CustomTextInput` already had them |
| `AppIcons.edit`, `expand`, `collapse` | 03, 04 | Sale-line edit, stopped-products toggle (chevron down and up, named by meaning). They do not mirror |
| `AppScaffold` home exception (docs) | 01 | The home hero replaces the app bar and paints under the status bar. Built in issue #18: `HomeView` is a plain `Scaffold`, and `HomeHeader` asks for light status-bar icons through an `AnnotatedRegion` |

## Deferred to the feature that first needs it

Each is real (the sceptic could not refute it) but has one feature behind it, or is not a widget.

| Gap | Feature | Note |
|---|---|---|
| `CustomNumericInput` emphasized value (~bold22, taller) | sales (02b, 03b) | Built in issue #12: `CustomTextInput`/`CustomNumericInput(emphasized:)` |
| `FormFooter` caption above the primary ("وفّر 100 ج.م") | sales (03) | Built in issue #12: `FormFooter(caption:)` |
| `QuantityStepper` field style (bordered, full width) | sales (03b) | Built in issue #12: `QuantityStepper(framed:)`. Litres step by whole units and are stored in millilitres (sales spec D4) |
| `CustomIconButton` outlined style takes a tone (blue pencil) | sales (03) | Built in issue #12; without a tone the icon stays `onSurface`, so the app bar's back button keeps its look |
| `CustomElevatedButton` text/ghost honour `tone` (grey "إلغاء", red "حذف") | sales (03) | Built in issue #12 for the text variant (grey «إلغاء»). «حذف» is an untoned outlined button (sales spec D10), so ghost still ignores `tone` |
| `CustomElevatedButton` tonal icon colour (green icon, dark label) | settings (09) | Built in issue #22: a tonal button with a tone draws its icon in the tone's `color` and its label in `onContainer`; 09's «تصدير Excel» buttons are its only caller |
| `AppListTile(showChevron:)` | sales (02) | Built in issue #14: `showChevron: false` hides the chevron and keeps the row tappable, so 02's invoice rows open their invoice (08) without one |
| `MetricTile` inline money (full-size bold ج.م) | sales (02) | Built in issue #12: `MetricTile(inlineMoney:)` |
| `SectionHeader` subtitle | products (04) | A sibling `Text` works meanwhile |
| Group thousands while typing ("1,000") | sales (03), debts (07b) | Built in issue #12: a whole-number `CustomNumericInput` groups while typing and keeps the caret after the same digit; `DigitsInputFormatter.wholeNumber` reads it and `DigitsInputFormatter.grouped` writes a Cubit's value. Debts reuses it in issue #16: 07b's amount groups as it is typed, and a pill writes «1,000» through `grouped` |
| `AppFormat`: time, short date, relative day, numeric date | all | Spec P1: build with the first caller. `AppFormat.time` built in issue #12 and `AppFormat.numericDate` («25/09/2026», Latin digits) in issue #14, for the invoice. Issue #16 built the short date, `AppFormat.dayMonthYear` («12 سبتمبر 2026»), and the relative day, `relativeDay` in `core/presentation/utils/` («النهارده», «امبارح», else «15 سبتمبر»), which 02's `DayNavigator` now calls |
| Stock line with ICU plurals ("12 جركن · 2.5 لتر سايب") | home, sales, products | Built for products in issue #6 (`ProductText.stockLine`); sales reuses it in issue #12 over a given stock (`stockLine(l10n, [stock])`), and home reuses it as is in issue #18 (home spec D4), so 01 words it as 04 does |
| `AppListTile` title emphasis (bold / regular / muted) | sales, products | A design question; normalise to `TS.semi14` unless the owner objects |

## Feature-local, not yet in the spec's table

| Widget | Feature | Shape |
|---|---|---|
| `StruckPrice` (built, issue #12) | sales (03, 03b) | List price struck through, no symbol, read as "كان 950" |
| `DeferredRemainderField` (built, issue #12) | sales (03) | "الباقي آجل": `FieldLabel` over a danger-tinted, field-shaped box, the amount at its start and «ج.م» at its end, read as one stop |
| `StoppedProductsSection` (built, issue #6) | products (04) | Collapsible card, collapsed by default: `DividedList(header:)` + `AnimatedSize`, the whole header one tappable target with `Semantics(expanded:)` |
| `PaymentAllocationPreview` (built, issue #16) | debts (07b) | Borderless grey panel: a `SectionHeader` and allocation rows. Built without "اختيار فاتورة معينة": no frame draws where picking an invoice goes (debts spec D10) |
| `ExportCard` (built, issue #22) | export (09) | The kit spec's `ExportButtonGrid`: a `SectionCard` with «تصدير Excel» and five equal-width tonal success buttons, at most three per row, as many as fit the widest label on one line. It lives in `lib/features/export/view/widgets/`, and the router puts it in `SettingsView.extraCards`, since settings imports no other feature |
| `BackupCard` (built, issue #24) | backup (09) | A `SectionCard`: the green backup icon beside «النسخ الاحتياطي · Google Drive» over a status line (running, waiting for the internet in `warning`, failed in `danger`, the last backup in `success`), the note, and «نسخ دلوقتي» (tonal info) and «استرجاع نسخة» (ghost) side by side. Its three sheets (the copies, the destructive confirmation, the first-backup question) are undrawn. The router puts it first in `SettingsView.extraCards` |
| `BackupStatusChip` (built, issue #24) | home (01) | «آخر نسخة 2:14 م» in white on a solid `blue700` pill, opposite the shop's name and under it with large text; hidden with no backup, not tappable. The frame's translucent white fails contrast (theming.md) |

`SaleLineCard` and its danger-tinted shortage variant (03's Castrol line) are built (issue #12).

## Refuted

- `MoneyText` without a symbol: `MetricTile(value:)` and plain `Text(AppFormat.money(...))` already
  draw every bare amount the frames show.
- `AppListTile` wrapping a trailing control (09): settings already composes the `Wrap` the rule asks
  for, and settings is the only caller.

## Questions row 7 opens

- The data model (page 4) says **sqflite**; the kit spec chose **Drift**.
- `settings` holds `language`; the app keeps it in `LocaleCubit`'s hydrated storage, out of backups.
  Settled in issue #20 (settings spec D1, D4): `settings` is one typed Drift row (the shop's name,
  phone and address and the default threshold) instead of 10's key/value rows; the language stays
  in `LocaleCubit`, and the currency is not stored, since the app is EGP only.
- `profit_entries` stores per-sale cost and price sums that `sale_lines` already carries
  (`cost_snapshot`, `unit_price`). Settled in issue #12 (sales spec D2): there is no
  `profit_entries`; 12 computes profit from `sale_lines`.
- The stock line reads "0 جركن مقفول · سالب 2 لتر سايب" in 01 and "0 جركن · سالب 2 لتر · راجع العدّ" in
  04; "2 عبوة مقفولة" should be "عبوتين مقفولتين". Settled in issue #18 (home spec D4): home reuses
  04's line, so 01's rows read «0 جركن · سالب 2 لتر · راجع العدّ» and «عبوتين»; flagged to the
  design owner.
- 04's stopped-products description ends "مقفولة افتراضيًا", which reads like a designer's note.
