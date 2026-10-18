# Debts — components across the winners

Components that emerge across the three winners (debts-A, statement-A, collection-B). Reuse is
marked **"same as products «name»"** against `../products/_components.md`. All paths under
`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib`.

Kit changes this group implies beyond products: **two additive kit extensions** (`ChoiceChips`
widget label, `SummaryRow` trailing override), **one new `AppIcons` glyph** (`hand-coins`; `phone`
already in kit, `info`/`ellipsis-vertical` from products), **four feature-local widgets**, **two
cubit changes** — no structural new shared kit.

---

## 1. DebtLedgerRow — the debts-tab row (feature-local)
- **Purpose:** dense two-line debtor row; the owed balance is the loudest signal.
- **Anatomy:** `Row[ QuietRail(§2) ; Expanded(Column[ Row[name maxLines:1 · `MoneyText` md danger] ; Row[bdi grouped phone «010 1234 5678» · «آخر دفعة {day}»/«لسه مفيش دفعات» · `CustomBadge` outline «بدون تليفون» when phone==null] ]) ; trailing `CustomIconButton` ⋮ ]`. Whole row `onTap:` → customer-statement (chevron suppressed).
- **States:** has-payments / silent (`payments.isEmpty` → rail) / no-phone (outline badge).
- **Tokens:** `--c-danger-ink` (balance), `--c-on-surface-variant` (meta), `--c-outline-variant`.
- **Replaces/extends:** **Replace** `features/debts/view/widgets/debtor_tile.dart` → `debt_ledger_row.dart` (`app_list_tile.dart` hardcodes title `maxLines:2`). **Mirrors the products `product_tile.dart` → `_ProductRow` rewrite** — *same approach as products, different payload.*
- **Used by:** debts/debts.

## 2. QuietRail — silent-debtor accent (feature-local)
- **Purpose:** separate silent debtors (no payment yet) from paying ones at a glance.
- **Anatomy:** 4px leading bar, inline-start.
- **States:** drawn **only** when `statement.payments.isEmpty`; absent otherwise.
- **Tokens:** `--c-outline` (grey400) — **never danger**; a meaning-carrying grey uses `--c-outline` for 3:1 (same token as statement's darkened-at-0% track, §7); a red rail on every (always-owed) row carries no info (summary C4).
- **Relation to products:** same 4px-leading-rail mechanism as products' **StatusRail**, but grey + a different trigger. *Not the products health rail; do not reuse its danger tone.*
- **Used by:** debts/debts rows.

## 3. TotalHeroHeader — owed-amount hero
- **Purpose:** lead both lists with the amount owed; demote the count.
- **Anatomy:** `SectionCard` → `Row[ Column(label + `MoneyText` **xxl** danger) ; Column(count) ]`. Debts tab: «إجمالي الديون» + `TS.bold22` count. Statement: «المتبقي عليه» + open-invoice count `TS.medium12` one line (graft #4) + hairline allocation hint when open>1.
- **States:** populated / zero-owed → success «خالص الحساب» (no red 0).
- **Tokens:** `--c-danger-ink`, `--c-on-surface-variant`; `AppRadii` card.
- **Reuses:** `core/widgets/section_card.dart` + `money_text.dart` — **same as products** `SectionCard`/`MoneyText` usage.
- **Used by:** debts/debts, debts/statement.

## 4. CustomSegmentedControl — sort toggle
- **Purpose:** sort one population — الأعلى مديونية / آخر دفعة.
- **Anatomy / states / tokens:** **same as products «CustomSegmentedControl»** (two segments, ≥48dp, selected = `--c-primary` fill).
- **Reused as-is:** `core/widgets/custom_segmented_control.dart`. **Binding differs:** wire to a sort mode on `DebtsCubit`, **not** a two-population filter (summary C3; no «خالصين» segment — `watchDebtors` is `remaining>0` only).
- **Used by:** debts/debts.

## 5. CustomBadge — outline + success variants
- **Purpose:** outline «بدون تليفون» (phone==null); success «خالصة» (paid-off invoice) / «هتتقفل» (closing invoice in the sheet).
- **Anatomy:** outline = `1px --c-outline-variant`, no fill; success = `--c-success-container` + `--c-success-ink`.
- **Extends:** `core/widgets/custom_badge.dart`. Outline variant = **same as products «CustomBadge» (outline)**; success tone reused from the existing kit.
- **Used by:** debts/debts (outline), statement (success paid-off), collection-sheet (success «هتتقفل»).

## 6. Row action sheet — ⋮ menu
- **Purpose:** collect / call straight from a list row without opening the statement.
- **Anatomy:** `showAppBottomSheet` → `ListTile[ تسجيل دفعة → showCollectionSheet ; اتصال → url_launcher tel ]` (اتصال only when `customer.phone != null`).
- **States:** two-action / one-action (no phone).
- **Stacking:** the menu must **pop before** `showCollectionSheet` (products' ⋮ opens the confirm directly; debts' ⋮ opens a menu → a second sheet), so the two sheets never stack.
- **Reuses:** `core/widgets/app_bottom_sheet.dart`. **Same component as products' stop-sheet host**, but a menu rather than a confirm (existing actions only; scope guard).
- **Used by:** debts/debts.

## 7. InvoiceLedgerRow — open-invoice ledger line (feature-local)
- **Purpose:** collapse the three-tile open-invoice card to one ruled line, remaining dominant.
- **Anatomy:** ruled `AppListTile` in a `DividedList`: title «فاتورة {number}», meta «{date} · `DebtInvoice.plate` · دفع {paid} من {total}» / «لسه مفيش دفعات», trailing `MoneyText` remaining + a thin `%` track, forward drill `chevron-left` (RTL: `chevron-right` is the back glyph, summary C7; the render draws «<» on open and paid-off rows).
- **States:** part-paid (% track) / 0%-paid (track darkened to `--c-outline`, graft #2 — not hidden) / paid-off → success «خالصة» + `chevron-left` (no % track).
- **Tokens:** `--c-danger-ink` (remaining), `--c-primary`/`--c-outline` (track), `--c-outline-variant` (rule).
- **Replaces:** feature-local `features/debts/view/widgets/invoice_ledger_row.dart` → replaces `deferred_invoice_card.dart`. *Same dense-ledger-row idea as DebtLedgerRow / products `_ProductRow`.*
- **Used by:** debts/statement.

## 8. SectionHeader — statement group labels
- **Purpose:** label the three statement sections (الفواتير المفتوحة / فواتير خالصة / سجل الدفعات).
- **Anatomy / tokens:** **same as products «SectionHeader»**.
- **Reused as-is:** `core/widgets/section_header.dart`. **Placement differs:** *over* `DividedList`s (products uses it inside `SectionCard`s) — both valid (summary C5).
- **Used by:** debts/statement.

## 9. FormFooter — sticky / sheet footer (default primary)
- **Purpose:** sticky «تسجيل دفعة» (statement, hidden at zero) and the collection sheet's «تأكيد الدفعة».
- **Anatomy:** full-width primary; `decorated:false` in the sheet. **No `primaryTone`** — default primary blue.
- **States:** default / `isLoading` (save spinner) / disabled via `onPrimary: null` when `state.error != null`.
- **Extends:** `core/widgets/form_footer.dart` — **same as products «FormFooter»**, but debts never passes `primaryTone` (products stop-sheet passes `warning`; debts = default primary, summary C2).
- **Used by:** debts/statement, debts/collection-sheet.

## 10. CollectionSheet — the payment sheet
- **Purpose:** record a payment; automatic oldest-first allocation (no invoice picker — scope guard D10).
- **Anatomy:** `AppBottomSheet(title «تسجيل دفعة», subtitle «{name} · عليه {amount} ج.م», icon `hand-coins`)` → `CustomNumericInput`(§11) + `ChoiceChips`(§12) + `PaymentAllocationPreview`(§13) + `SummaryRow`(§14) + `FormFooter`(§9).
- **States:** populated / busy (chips dim, footer spinner) / over-balance (live error, preview kept) / settled (after==0 → success «خالصة»).
- **Reuses:** `core/widgets/app_bottom_sheet.dart`, `sheet_header.dart`. **Same shell as products' stop-sheet**; content is an input form, not a confirm.
- **Used by:** debts/collection-sheet (opened from the row sheet §6 and the statement footer §9).

## 11. CustomNumericInput — amount field
- **Purpose:** the المبلغ field, piaster-safe.
- **Anatomy / states:** `allowDecimal: true`, suffix «ج.م», `errorText`; emphasized weight (`TS.bold22` cap, graft).
- **Reused as-is:** `core/widgets/custom_numeric_input.dart` — **same as products «CustomNumericInput»**.
- **Cubit change:** `CollectionCubit.amountChanged` must **keep** the last-valid `value`/`allocations` and only set `error` (today it nulls them, so the preview vanishes on over-balance). «كل المتبقي» fills the exact `remaining`, not `piasters ~/ 100` (P0).
- **Used by:** debts/collection-sheet.

## 12. ChoiceChips — framed-money presets
- **Purpose:** «كل المتبقي» · 500 · 1,000 as tappable presets, each carrying the «ج.م» money frame.
- **Anatomy:** chip row; label is a **widget** (so it can hold `MoneyText`).
- **States:** resting / selected (كل المتبقي prominent) / dimmed while busy.
- **Tokens:** `--c-primary` (selected), `--c-outline-variant`.
- **Extends:** `core/widgets/choice_chips.dart` — **kit change:** accept a widget label (today `List<(T,String)>`). New vs products.
- **Used by:** debts/collection-sheet.

## 13. PaymentAllocationPreview — the oldest-first split (feature-local)
- **Purpose:** show the automatic allocation as a reference (not a pending payment).
- **Anatomy:** toned/bordered container, header «التوزيع · الأقدم أولاً», rows = `AppListTile` with trailing `MoneyText` sm + `CustomBadge` success «هتتقفل» / Text «يفضل {amount}».
- **States:** full-close / partial («يفضل») / kept-visible during over-balance edit.
- **Tokens:** `--c-surface`/`--c-outline-variant` (container), `--c-success-ink` (هتتقفل), `--c-on-surface-variant` («يفضل» neutral).
- **Extends:** `features/debts/view/widgets/payment_allocation_preview.dart` (existing; add 1px border + money frame). Feature-local.
- **Used by:** debts/collection-sheet.

## 14. SummaryRow — after-balance line
- **Purpose:** «المتبقي عليه بعد الدفعة» — success «خالصة» at 0, danger money otherwise (never a red «0 ج.م»).
- **Anatomy:** label + trailing amount / override.
- **States:** positive (danger `MoneyText`) / zero (success «خالصة» via `saleBadgePaidOff`).
- **Tokens:** `--c-danger-ink`, `--c-success-ink`.
- **Extends:** `core/widgets/summary_row.dart` — **kit change:** optional amount / trailing-override slot so it can show «خالصة» instead of «0 ج.م». New vs products.
- **Used by:** debts/collection-sheet; the zero-owed idea is shared with statement's «خالص الحساب» (§3).

## 15. MoneyText — the money frame
- **Purpose:** every amount — number then «ج.م» half-size SemiBold, Latin digits, grouped.
- **Reused as-is:** `core/widgets/money_text.dart` — **same as products «MoneyText»**. Tiers here: xxl (hero), md (debt row), sm (allocation/paid-off), inline (meta). One convention per screen.
- **Used by:** all three surfaces.

## 16. Empty / loading / error states
- **Purpose:** the three non-populated states.
- **Anatomy:** `CustomEmptyView` (warm «كله متحصّل…» on the tab), kit `CircularProgressIndicator` (**no skeleton**), `CustomErrorView` (statement graft #1 — `StatementError` is live).
- **Reused as-is:** `core/widgets/custom_empty_view.dart`, `custom_error_view.dart`, `scrollable_center.dart` — **same as products** (loading = kit spinner, products conflict #7 carried).
- **Used by:** debts/debts, debts/statement, debts/collection-sheet (busy/error).

## 17. AppScaffold — app bar
- **Purpose:** the screen shell.
- **Anatomy:** debts tab = title «المديونيات», **no** primary action (no create-debtor domain action, summary C6); statement = title `customer.name`, subtitle isolated phone, trailing call `CustomIconButton`, back `chevron-right` (RTL, summary C7).
- **Reused as-is:** `core/widgets/app_scaffold.dart` — **same as products «AppScaffold»**.
- **Used by:** debts/debts, debts/statement.

## 18. AppIcons entries
- **Add (one new):** `hand-coins` (e5b8, collection sheet header) — the only genuinely new glyph.
- **Reuse:** `phone` (0xe133, statement call) already in `app_icons.dart`; `info` (statement allocation hint) and `ellipsis-vertical` (row ⋮) are **same as products §9** (that group adds them).
- **Extends:** `app/theme/app_icons.dart`. Lucide only.

---

## Feature-local rewrites / deletions
- **Replace** `features/debts/view/widgets/debtor_tile.dart` → `debt_ledger_row.dart` (§1) + `QuietRail` (§2).
- **Replace** `deferred_invoice_card.dart` → `invoice_ledger_row.dart` (§7).
- **Extend** `payment_allocation_preview.dart` (§13).
- **Cubits:** `DebtsCubit` gains a sort mode (§4); `CollectionCubit.amountChanged` keeps last-valid (§11).

## Reused unchanged (same as products)
`app_scaffold.dart`, `app_search_bar.dart`, `section_card.dart`, `section_header.dart`,
`divided_list.dart`, `app_list_tile.dart`, `money_text.dart`, `custom_segmented_control.dart`,
`custom_icon_button.dart`, `custom_elevated_button.dart`, `custom_numeric_input.dart`,
`custom_badge.dart` (outline, from products), `app_bottom_sheet.dart`, `sheet_header.dart`,
`custom_empty_view.dart`, `custom_error_view.dart`, `scrollable_center.dart`.
