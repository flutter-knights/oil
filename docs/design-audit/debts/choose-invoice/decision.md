# debts/choose-invoice — decision

NEW surface (debts D10): direct a collection to a chosen open invoice instead of the implicit
oldest-first `allocate()`. Lives **inside** the collection sheet (07b) over the dimmed statement (07);
no new route, no schema change. UX judge scores hierarchy/brand/rtl/a11y/density; Flutter judge scores
flutter_cost/perf.

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| a | 3 | 5 | 5 | 4 | 5 | 2 | 4 | 28 |
| b | 4 | 5 | 4 | 5 | 4 | 5 | 5 | **32** |
| c | 5 | 4 | 5 | 4 | 4 | 3 | 5 | 30 |

**Winner:** variant-b

## Justification

B «نفس السهم، مظبوط» takes the top total and both judges' recommendation. This surface lives *inside*
the shipped collection-sheet-B winner, and B is that winner's faithful evolution: one
`CustomSegmentedControl` «الأقدم الأول | اختار فاتورة» bolted on, chosen mode reveals selectable
`InvoiceLedgerRow`s in oldest-first order (selected in place, never floated), single-target, spill
oldest-first so «كل المتبقي» keeps its meaning. It matches the forward spec's own locked defaults
one-for-one (toggle, chooser hidden in editing, single-not-split v1, spill-not-cap, chosen-first
reorder) and is the cheapest to ship — an additive edit that leaves `allocate()` and both tables
unchanged, reordering the open list chosen-first before `allocate()`. It carries the property
collection-sheet-B won on: the after-balance «خالصة» stays above the pinned footer at 1.3×. Its
stale-pick error is an amber `CalloutPanel` — the semantically correct tone for a recoverable,
non-destructive event (C uses a red danger snackbar; a destructive-looking treatment on a
non-destructive state is the «read clearly and safely» trap). A is the richest but costs the most:
per-row amount fields plus a «باقي للتوزيع» pool that must reach 0 is real friction for the common
one-invoice collection, it needs an `addCollection` signature change to explicit allocations, and it
carries a whole-pound/piaster deadlock risk that can leave its pool-zero confirm permanently disabled.
C has the best hierarchy (the before→after balance flip) but pays the second-highest build cost,
over-heats the error, and is the tallest sheet at scale.

**Graft from a runner-up:** take C's before→after framing in spirit for the confirm moment — the
`SummaryRow` «المتبقي عليه بعد الدفعة» already carries the "after" number; word it so the directed
outcome reads as a single before→after beat («هيبقى عليه {amount}») without C's bespoke debts-local
card or its reordering of the sheet.

## Flutter mapping (winner — variant B)

Opens via `showAppBottomSheet<CollectionOutcome>` (`lib/core/widgets/app_bottom_sheet.dart`) over the
dimmed customer statement (07); the scrim + statement are the host, not re-implemented. This is an
additive edit to the shipped collection-sheet-B, not a new sheet.

```
AppBottomSheet(title «تسجيل دفعة», subtitle «{name} · عليه {amount} ج.م», icon: AppIcons.handCoins)
 └ Column(spacing s10/s12)
    ├ CustomSegmentedControl(الأقدم الأول | اختار فاتورة) bound to a mode    custom_segmented_control.dart
    ├ [chosen mode only] DividedList of selectable InvoiceLedgerRow          divided_list.dart
    │     AppListTile(onTap:, showChevron: false, leading: circle / circle-check glyph)
    │     listed in statement oldest-first order (selected IN PLACE, never floated)
    ├ CustomNumericInput(label المبلغ, allowDecimal: true, suffix ج.م, errorText)  custom_numeric_input.dart
    ├ ChoiceChips(كل المتبقي + 500 + 1,000, framed money labels)              choice_chips.dart
    ├ PaymentAllocationPreview — header «التوزيع · من الفاتورة المختارة» when directed, pass the reordered list
    │                                            features/debts/view/widgets/payment_allocation_preview.dart
    └ SummaryRow(المتبقي عليه بعد الدفعة) — success «خالصة» at 0 / danger money otherwise   summary_row.dart
 footer: FormFooter(decorated: false, onPrimary: state.error == null ? submit : null)   form_footer.dart
 error:  warning CalloutPanel on the stale-pick failure                      callout_panel.dart
```

**Reuse as-is** (all under `lib/core/widgets/` unless noted): `AppBottomSheet`, `SheetHeader`
(`app_bottom_sheet.dart`), `CustomSegmentedControl`, `DividedList` (`divided_list.dart`),
`AppListTile` (`app_list_tile.dart` — has `leading`/`onTap`/`showChevron`, **no `selected:` param**),
`CustomNumericInput`, `ChoiceChips`, `PaymentAllocationPreview`
(`features/debts/view/widgets/payment_allocation_preview.dart`), `SummaryRow`, `MoneyText`,
`FormFooter`, `CalloutPanel`.

**Must build first (shared across all variants, not a discriminator):** `InvoiceLedgerRow`
(`features/debts/view/widgets/invoice_ledger_row.dart`) is UNBUILT in both worktrees —
statement-A planned it but nobody landed it. Every variant needs it. The selection affordance is
`AppListTile.leading` carrying a new `circle` / `circle-check` glyph plus
`Semantics(selected:, inMutuallyExclusiveGroup: true)` — **not** a Material `Radio` (`groupValue` is
deprecated on Flutter 3.44.6).

**Cubit (the reversal — directed allocation, no reversal of records):** `CollectionCubit` gains a
chosen `saleId?` (null = oldest-first) + `invoiceChosen(int id)` + the mode toggle. The allocations
getter = `allocate(value, saleId == null ? open : [chosen, ...rest])` — **`allocate()` unchanged**.

**Data-source method:** `addCollection(int customerId, Money amount, {int? saleId}) → Future<List<int>>`.
Same two tables (`payments(source:'collection')` + `payment_allocations`); inside the existing
`db.transaction` it re-reads the open invoices, reorders them chosen-first, then runs `allocate()`.
`closed` is built from `allocation.saleId`, so **no positional re-indexing is needed** — the builder
reports' shared "index closed-ids against the reordered list" warning is moot on the verified path.
Stale pick (a chosen invoice another collection closed between pick and confirm) surfaces cleanly from
the in-txn re-read; give it a distinct `Failure` (e.g. `InvoiceClosedFailure`) so the view can word
«الفاتورة اللي اخترتها اتقفلت دلوقتي» instead of the generic `genericError`.

**New AppIcons glyphs** (`lib/app/theme/app_icons.dart`, Lucide, vendored): `circle` (e0f8),
`circle-check` (e0f7) for the selection dot.

**`--p-*` proposals:** none — all colours map to existing `--c-*` (debts never passes `primaryTone`;
the footer stays default-primary, as it is not destructive).

**Schema note:** no schema change. This surface only redirects which `saleId`s `allocate()` writes and
in what order — the two tables and schema v1 are untouched. (The hard-delete-vs-`voidedAt` question
belongs to the sibling void flows, not here.)

## New ARB copy (Egyptian register)

Quote existing keys where they already fit: `recordPayment` «تسجيل دفعة», `payAll` «كل المتبقي»,
`fieldAboveRemaining` «أكبر من المتبقي عليه», `confirmPayment` «تأكيد الدفعة», `collectionSaved`,
`collectionSavedClosedOne`, `collectionSavedClosedMany`, `saleBadgePaidOff` «خالصة».

New keys:

| key | value |
|---|---|
| `oldestFirstMode` | الأقدم الأول |
| `chooseInvoiceMode` | اختار فاتورة |
| `directedAllocationHeader` | التوزيع · من الفاتورة المختارة |
| `collectionStaleInvoice` | الفاتورة اللي اخترتها اتقفلت دلوقتي — راجع المبلغ |

## Open questions (owner/eng, ≤5)

1. Directed collection: **spill** the excess oldest-first (drawn) or **cap** at the chosen invoice's
   remaining? (Spill keeps «كل المتبقي» meaningful.)
2. **Split** one collection across several chosen invoices, or single-target only (drawn)?
3. Should tapping a row **pre-fill** that invoice's remaining into the amount (C's behaviour), or leave
   the typed amount and only reorder the allocation (B's behaviour)?
4. The `Payment` model has no `source`, so a sale down-payment is indistinguishable from a collection in
   `Statement.payments` — flagged for the sibling void-collection flow, not blocking here.
5. `open.length == 1` → hide the whole chooser (plain collection sheet). Confirm that's the wanted
   collapse.

## Estimated effort: S

Additive edit to the shipped collection-sheet-B: one `CustomSegmentedControl`, selectable
`InvoiceLedgerRow` (itself a shared prerequisite), a `saleId?` + reorder on the cubit, and a `{int? saleId}`
param on `addCollection`. `allocate()` and both tables unchanged.

## Skills used
design:design-critique, design:accessibility-review, design:design-handoff, flutter-build-responsive-layout
