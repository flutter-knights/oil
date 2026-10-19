# Corrections — components across the winners

Components that emerged across the three winners (void-sale-B, void-payment-B, choose-invoice-B).
Reuse is marked **"same as `<group>` `<name>`"** against `../../sales/_components.md`,
`../../debts/_components.md` and `../inventory-maintenance/_components.md`. Kit paths under
`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib`; models/ARB read read-only from
current main `/Users/sameh/Documents/flutter_projects/oil/lib`.

**Net kit cost: no new structural kit.** Three additive extensions (`FormFooter.primaryLabel`
optional, `CustomSnackBar.action`, `PaymentAllocationPreview` reverse-mode flag + selectable
`InvoiceLedgerRow` leading), three `AppIcons` glyphs, **two new Cubits + one Cubit extension**, three
new data-source methods, one new model (`VoidPreview`), one model field (`Payment.source`), one new
`Failure`.

---

## 1. DangerConfirmSheet — the destructive confirm shell — **same as Products §6 / inventory-maintenance §8, danger-toned**
- **Purpose:** the single-action destructive confirmation for a ledger reversal.
- **Anatomy:** `AppBottomSheet` (SheetDragHandle, 14px) + `SheetHeader` (danger tile
  `--c-danger-container`/`--c-danger-ink`, glyph **rotate-ccw**, title + subject subtitle) + body +
  `FormFooter(primaryTone: AppTone.danger, [ghost][primary])` — primary on the **right** in RTL.
- **States:** confirm / inProgress (`isLoading` spinner, both disabled, scrim, no dismiss) / blocked
  (void-sale only, lone ghost) / done (pop + snackbar) / error (sheet kept, snackbar).
- **Tone vs the sibling group:** inventory-maintenance's confirm is the **same shell in warning amber**
  (إيقاف, recount large-delta). Here it is **danger red** — the only structural difference is the tone.
- **Reuses:** `core/widgets/app_bottom_sheet.dart`, `form_footer.dart` (danger primary via `primaryTone`,
  products §4). **Extension:** `FormFooter.primaryLabel` made optional (or a disabled primary) for
  void-sale's blocked lone-ghost footer.
- **Used by:** sales/void-sale, debts/void-payment.

## 2. Reversal subject header — the thing being undone — **same as sales invoice subject row**
- **Purpose:** show *which* sale / collection is being reversed, before the effects.
- **Anatomy:** void-sale = «فاتورة {id}» + `CustomBadge` (sale mode, soft) + `MoneyText` total +
  `salePaidLine` «مدفوع {paid} · باقي {remaining}» on آجل; void-payment = «{amount} ج.م · {date}» in the
  `SheetHeader` subtitle. Plain `Column` / `SheetHeader` subtitle — not a new widget.
- **Reuses:** `custom_badge.dart` (soft payment badge, **same as sales §3**), `money_text.dart`
  (**same as debts §15**), `ProductText`/`SaleText` plurals.
- **Used by:** void-sale (subject row), void-payment (header subtitle).

## 3. ReversePaymentAllocationPreview — the re-open list — **extends debts §13**
- **Purpose:** show which invoices re-open (and which merely grow) when a collection is voided.
- **Anatomy:** the existing `payment_allocation_preview.dart` run **in reverse**: header «الفواتير اللي
  كان عليها التحصيل ده», one `AppListTile` per touched invoice, trailing Column = «+{amount}» `MoneyText`
  (ltr-isolated) + `paidOff` → `CustomBadge.warning` «هتتفتح تاني» / still-open → neutral «يبقى عليها
  {amount} ج.م».
- **States:** re-opens-a-paidOff (warning badge) / grows-a-still-open (neutral) / mixed.
- **Tokens:** `--c-warning-container`/`--c-warning-ink` («هتتفتح تاني» = the آجل colour),
  `--c-on-surface-variant` (grows-only), `--c-danger-ink` (the delta amounts via the after row §4).
- **Extends:** `features/debts/view/widgets/payment_allocation_preview.dart` — **a mode flag** (run the
  rows backward, swap «هتتقفل» → «هتتفتح تاني»). No new structural widget.
- **Used by:** debts/void-payment.

## 4. Danger SummaryRow — after-balance, promoted — **same as debts §14, danger tone**
- **Purpose:** the new balance after the reversal, as the loudest number in the sheet (C-graft: promote
  it, don't bury it).
- **Anatomy:** `SummaryRow(tone: danger)` «المتبقي عليه بعد الإلغاء» {afterBalance}; full-width danger
  container.
- **Reuses:** `core/widgets/summary_row.dart` (with the optional-amount / trailing-override slot
  **debts §14** already adds). Same widget the collection sheet uses for «المتبقي عليه بعد الدفعة».
- **Used by:** **both** voids — the single after-balance row, keyed `owesAfterVoid` (summary C7). void-sale
  drops its own `voidSaleBalance*` keys and the StockPill-pair balance-flip; the money reversal is this
  row, the stock reversal is §6.

## 5. Blocked CalloutPanel — collected-invoice stop — **same as kit CalloutPanel (inventory-maintenance §7)**
- **Purpose:** the hard block when an آجل sale has collections allocated against it.
- **Anatomy:** `CalloutPanel` «الفاتورة دي عليها تحصيل» + body «لازم تلغي التحصيل الأول…» + action
  «افتح كشف الحساب» → `context.push(/customer-statement, extra: customerId)` **by path** (sales never
  imports debts). The confirm primary is absent; the footer is a lone ghost (§1).
- **Tone:** **warning amber** (summary C10) — this is a "go undo the collection first" panel, the same
  shape and tone as inventory-maintenance restock's negative-base callout, **not** danger. The sheet
  **header** stays danger (it belongs to the void flow); only this panel is warning.
- **Reuses:** `core/widgets/callout_panel.dart`, the existing `AppIcons.warning` (alert-triangle) glyph.
  **New AppIcons:** `file-text` (the action).
- **Used by:** sales/void-sale (blocked state).

## 6. StockPreview + balance-flip pills — before→after (gated graft) — **same as inventory-maintenance §3 / §2**
- **Purpose:** void-sale's optional itemised reversal — per-line stock restore + an آجل balance flip.
- **Anatomy:** inventory-maintenance's `StockPreview` idiom, **stock-only**: `StockPill(before)` →
  `AppIcons.arrowDown` (stacked, scale-safe) → `StockPill(after)`, plus a neutral signed-diff
  `CustomBadge` «يرجع {qty}» per non-usedOil line. The **money** reversal (آجل after-balance) is **not**
  drawn here — it is the danger `SummaryRow` (§4, `owesAfterVoid`); StockPill never carries money (C7).
- **Gating:** **additive and gated** — ships after the sealed/loose restore rule and the richer
  `voidPreview` scope settle; the baseline `voidSaleBody*` prose line ships first. The gate is an **eng**
  one (void-sale decision Q4), not an owner question. Resolves summary conflict C7.
- **Reuses:** the inventory-maintenance feature-local `StockPreview`, `custom_badge.dart` `StockPill`
  preset (**same as inventory-maintenance §2 / Products `StockPill`**). No new green tone.
- **Used by:** sales/void-sale (gated).

## 7. Selectable InvoiceLedgerRow — pick an open invoice — **extends debts §7**
- **Purpose:** choose which open invoice a collection is directed to.
- **Anatomy:** the (unbuilt, shared-prerequisite) `InvoiceLedgerRow` with a **selection leading**
  (`AppListTile.leading` = `circle` / `circle-check` glyph) + `showChevron: false`, listed in statement
  oldest-first order, selected **in place** (never floated). Selection via `Semantics(selected:,
  inMutuallyExclusiveGroup: true)` — **not** a Material `Radio` (`groupValue` deprecated on 3.44.6).
- **States:** unselected / selected / single-open (`open.length == 1` → chooser hidden entirely).
- **Extends:** `features/debts/view/widgets/invoice_ledger_row.dart` (**same base as debts §7**;
  `app_list_tile.dart` has `leading`/`onTap`/`showChevron`, **no `selected:` param**). **New AppIcons:**
  `circle`, `circle-check`.
- **Used by:** debts/choose-invoice.

## 8. CustomSegmentedControl — mode toggle — **same as products §3 / debts §4**
- **Purpose:** «الأقدم الأول | اختار فاتورة» — oldest-first vs directed.
- **Reused as-is:** `core/widgets/custom_segmented_control.dart`. Binding = a mode on `CollectionCubit`.
- **Used by:** debts/choose-invoice.

## 9. PaymentAllocationPreview (directed) — the chosen-first split — **same as debts §13**
- **Purpose:** show the directed allocation (chosen invoice first, then oldest-first spill).
- **Anatomy:** the collection-sheet §13 preview, header «التوزيع · من الفاتورة المختارة», a «المختارة»
  badge on the chosen row; fed the list reordered chosen-first before `allocate()`.
- **Reuses:** `features/debts/view/widgets/payment_allocation_preview.dart` — same widget, reordered
  input, no reverse flag (that is §3's).
- **Used by:** debts/choose-invoice.

## 10. CollectionSheet shell — the host for choose-invoice — **same as debts §10**
- **Purpose:** record a payment; choose-invoice is an **additive edit**, not a new sheet.
- **Reuses as-is:** `AppBottomSheet` + `SheetHeader` (`hand-coins`), `CustomNumericInput` (§11),
  `ChoiceChips` (§12), `SummaryRow` (§14), `FormFooter` (**default** primary «تأكيد الدفعة»,
  `onPrimary: null` on error — **not** danger; choose-invoice is non-destructive). All **same as debts**.
- **Used by:** debts/choose-invoice.

## 11. CustomSnackBar — result + action slot — **same as inventory-maintenance (solid), + action extension**
- **Purpose:** done / error feedback over the host screen.
- **Anatomy:** solid `CustomSnackBar.showSuccess` / `showError` (green / red fills, kit-enforced —
  overrides any dark mock fill). **Extension:** an additive `action(label, onTap)` slot + longer
  duration/offset, needed for void-sale done «اعمل فاتورة جديدة» → `/new-sale` (void+re-enter follow-on).
- **States:** success (+ optional action) / error (sheet or form kept).
- **Extends:** `core/widgets/custom_snackbar.dart`.
- **Used by:** void-sale (done + action, error), void-payment (done, error), choose-invoice (saved,
  error — the recoverable **stale-pick** uses a **warning `CalloutPanel`** inline, not the snackbar).

## 12. FormFooter — danger / default footer — **extends products §4 / same as debts §9**
- **Anatomy:** the two voids = **side-by-side 50/50** ghost + danger primary (stop-sheet-B idiom,
  primary on the right in RTL), imperative primary «ألغِ الفاتورة» / «ألغِ التحصيل», ghost «سيبها» /
  «سيبه» (§1, summary C6); choose-invoice = default primary + ghost (§10). `isLoading` =
  spinner-replaces-child, no label.
- **Extensions:** `primaryTone: AppTone.danger` (products §4 proposal, reused); **`primaryLabel` made
  optional** for void-sale's blocked lone-ghost footer.
- **Used by:** all three.

## 13. MoneyText — the money frame — **same as debts §15 / sales**
- **Reused as-is:** `core/widgets/money_text.dart`. Tiers: total (void-sale subject), delta «+{amount}»
  (void-payment, ltr-isolated), after-balance (danger summary), amount field (choose-invoice).
- **Used by:** all three.

## 14. AppIcons entries — **extends `lib/app/theme/app_icons.dart`, Lucide only**
- **Add:** `rotate-ccw` (e148, the unified void/undo glyph — both voids, summary C5), `file-text`
  (افتح كشف الحساب, void-sale blocked), `circle` + `circle-check` (choose-invoice selection).
- **Reuse:** `hand-coins` (collection sheet header, **debts §18**), `ellipsis-vertical` (02/07 row ⋮,
  **same as sales §14 / debts §18**). **`trash-2` (e18e) is retired from the voids** (summary C5) and
  stays the expense-delete glyph only.

---

## Entry-point affordances (summary conflicts C1–C4)
- **08 invoice** — void-sale via an **app-bar trailing ⋮ / destructive action**, **not** the footer
  (current-main footer = WhatsApp + Share, full). Canonical entry.
- **02 sales row** — optional **trailing ⋮ → menu** «فتح الفاتورة · إلغاء الفاتورة»; chevron suppressed,
  row-tap still → invoice (global #6, mirrors the expense-row ⋮).
- **07 statement** — the سجل الدفعات row gains a **trailing ⋮ → «إلغاء التحصيل»** (no forward chevron);
  `source:'sale'` rows show no ⋮ + hint «المقدّم بيتلغي مع الفاتورة».
- **choose-invoice** — lives **inside** the collection sheet (07b) via the §8 toggle; no new route.
- **done-nav** — void-sale **pops to the caller** (02 / 07 / post-save 03), never a hard-jump to 02.

## New Cubits / data-source methods / models
- **`VoidSaleCubit(SalesRepository)`** (factory) — `loading(preview) | confirm | blocked | inProgress |
  done | error`; navigation/snackbars in the view `BlocListener`, not the Cubit.
  - **`SalesLocalDataSource.voidPreview(int saleId) → VoidPreview`** — one join
    `payment_allocations → payments` over the shared tables (sales never imports debts): `{collectedAmount
    (source=='collection'), atSaleAmount (source=='sale'), customerId, takesStock}` + gated per-line
    `{productId, usedOil, qty, countsBottles, currentSealedQty, currentLooseMl}` + `customerRemaining`.
  - **`SalesRepository.voidPreview`** → `guard() → Either<Failure, VoidPreview>`.
  - **`SalesLocalDataSource.voidSale(int id)`** — one `db.transaction`: re-check the collection block
    inside the txn, restore stock per non-usedOil line, delete the `source:'sale'` payment + allocation,
    delete `sale_lines`, delete (or flag) the `sales` row. Atomic.
  - **`SalesRepository.voidSale(id)`** → `guard()`.
  - **New model `VoidPreview`** (`features/sales/model/`), plain `Equatable`, no JSON.
- **`VoidCollectionCubit(DebtsRepository)`** (factory, mirrors `CollectionCubit`) — `confirm | inProgress
  | error`; the host `StatementCubit.watchStatement` re-emits the done statement.
  - **`DebtsLocalDataSource.voidCollection(int paymentId) → Future<List<int>>`** (re-opened saleIds) —
    one `db.transaction`: delete `paymentAllocations where paymentId`, then delete `payments where id`
    (FK order); mirror of `addCollection`.
  - **`DebtsRepository.voidCollection`** → `guard() → Either<Failure, List<int>>`.
  - **Model field `Payment.source`** (`'sale'|'collection'`) mapped from the existing `payments.source`
    column (`payments_table.dart:12`) in `_Ledger.statement()` — summary C9. (Model-only; the column
    ships already.)
- **choose-invoice — `CollectionCubit` extended** (no new Cubit): a chosen `saleId?` (null =
  oldest-first) + `invoiceChosen(int id)` + the mode toggle. Allocations getter =
  `allocate(value, saleId == null ? open : [chosen, ...rest])` — **`allocate()` unchanged**.
  - **`DebtsLocalDataSource.addCollection(int customerId, Money amount, {int? saleId}) → Future<List<int>>`**
    — inside the existing `db.transaction`, re-read open, reorder chosen-first, run `allocate()`; same
    two tables, schema untouched.
  - **New `Failure` `InvoiceClosedFailure`** — the stale-pick case (a chosen invoice another collection
    closed between pick and confirm), worded «الفاتورة اللي اخترتها اتقفلت دلوقتي» via the amber
    `CalloutPanel`, not `genericError`.

## `--p-*` proposals
**None.** Every colour maps to existing `--c-*`; brand is fixed. The only deltas are code, not colour:
`FormFooter.primaryLabel` optional, `CustomSnackBar.action`, the `PaymentAllocationPreview` reverse flag
+ selectable `InvoiceLedgerRow` leading, and the four `AppIcons` additions (§14).

## Reused unchanged (from sales / debts / inventory-maintenance + kit)
`app_bottom_sheet.dart`, `app_list_tile.dart`, `divided_list.dart`, `section_header.dart`,
`custom_numeric_input.dart`, `choice_chips.dart`, `custom_badge.dart`, `custom_elevated_button.dart`,
`custom_icon_button.dart`, `custom_error_view.dart`, `app_scaffold.dart`, `money_text.dart`,
`app_tone.dart`; `features/debts/view/widgets/payment_allocation_preview.dart`,
`features/sales/view/widgets/sale_text.dart`, `features/products/view/widgets/product_text.dart`,
the inventory-maintenance feature-local `StockPreview`.
