# debts/void-payment — decision

A **new** destructive-confirm surface (addendum corrections group): reverse one
`source:'collection'` payment from the statement (07) payment-history row. The invoices the
collection had paid **re-open**, and the customer's balance goes back up. Danger-toned
`AppBottomSheet` over the dimmed statement, composing the shipped debts winners (statement-A,
collection-sheet-B) run in reverse.

## Rubric (consolidated from both judges — UX judge: hierarchy/brand/rtl/a11y/density; Flutter judge: flutter_cost/perf)

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | **total** |
|---|---|---|---|---|---|---|---|---|
| a «الكشف بالتفصيل» | 3 | 4 | 4 | 4 | 4 | 3 | 5 | **27** |
| **b «نفس السهم»** | 4 | 4 | 5 | 4 | 4 | 5 | 5 | **31** |
| c «قبل وبعد» | 4 | 4 | 5 | 4 | 4 | 3 | 5 | **29** |

**Winner:** variant-b

## Why

B is the highest total **and** wins the two axes the addendum (§3) makes central — faithful
composition of the shipped sales/debts winners, and cheapest Flutter. Verified against
current-main read-only: B is a near-1:1 reverse run of `payment_allocation_preview.dart` inside
the shipped `AppBottomSheet` + danger `SheetHeader` + `FormFooter(primaryTone: danger)`, so it
introduces no new structural kit, and its done-state is the most faithful statement-A re-emit
(ruled `AppListTile` rows, remaining-dominant, darkened-at-0% track, plus the full
`source:'sale'` مقدّم vs tappable `source:'collection'` contrast). It is also the only variant
that expresses **both** required re-open row types honestly and asymmetrically — a `paidOff`
invoice re-opens («هتتفتح تاني»), a still-open invoice merely grows («يبقى عليها {amount}»).

Adversarial check killed both challengers: **C** leans on the inventory-maintenance
before→after `StockPreview` idiom, but grep confirms StockPreview is **not** in current-main
code — so C's balance pair is a net-new custom widget (flutter_cost 3, not 4), and its binary
state-flip encoding structurally **cannot** draw the open-stays-open case the audit requires.
**A** triple-encodes re-open (badge + money-flip + delta pill), carries the highest build cost
(a bespoke arithmetic strip), and diverges from statement-A's ruled rows. B's lone deviation — a
dark snackbar fill where `CustomSnackBar.showSuccess` actually renders `colors.solid` (green) —
is kit-enforced and self-corrects in the Flutter build, so it does not move the decision.

**Graft from a runner-up (C):** adopt C's **outcome-led framing** — give the after-balance more
weight as the thing read first. B already carries a danger `SummaryRow` «المتبقي عليه بعد
الإلغاء»; promote it so the new balance is the loudest number in the sheet, not just the closing
line. (Do **not** adopt C's before→after pair widget — it is unbuilt and cannot express the
grows-only row.)

## Flutter mapping (winner)

**Host / entry:** statement-A (`debts/statement/decision.md`). Entry = tapping a
`source:'collection'` row in سجل الدفعات. The re-open preview is a **pure computation** over the
`Statement` already in cubit state — no extra query.

**Widget tree**
```
showModalBottomSheet → AppBottomSheet (SheetDragHandle + danger SheetHeader: rotate-ccw tile / «إلغاء التحصيل» / «1,300 ج.م · 22 سبتمبر»)
└ Column
   ├ Text  — one neutral consequence line (onSurfaceVariant), conditional on the rows
   ├ ReversePaymentAllocationPreview   // the EXISTING preview with a reverse mode flag
   │   └ AppListTile per touched invoice, trailing Column:
   │        +{amount} MoneyText (ltr-isolated)
   │        paidOff → CustomBadge.warning «هتتفتح تاني»
   │        still-open → neutral «يبقى عليها {amount} ج.م»
   ├ SummaryRow(tone: danger) «المتبقي عليه بعد الإلغاء»  {afterBalance}   // promoted = loudest (C graft)
   └ FormFooter(primaryTone: AppTone.danger, primaryLabel: «إلغاء التحصيل»,
               secondaryLabel: «رجوع», isLoading)
```
**Done state** = `StatementCubit.watchStatement` re-emit: `DividedList` of `AppListTile` open
rows (remaining-dominant `MoneyText` + darkened-0% % track) + فواتير خالصة + سجل الدفعات (a
`source:'sale'` مقدّم row, no void, hint «المقدّم بيتلغي مع الفاتورة» + a tappable
`source:'collection'` row) + sticky «تسجيل دفعة» footer + `CustomSnackBar.showSuccess`.

**Reused kit** (`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets/`):
`app_bottom_sheet.dart` (sheet host + drag handle + header slot), `form_footer.dart`
(danger primary via `primaryTone`, ghost «رجوع», `isLoading` spinner), `summary_row.dart`,
`money_text.dart`, `custom_badge.dart` (warning «هتتفتح تاني»), `custom_snackbar.dart`
(`showSuccess` → `colors.solid` green — overrides the mock's dark fill),
`custom_error_view.dart` / inline `failure.localized`, `app_list_tile.dart`,
`divided_list.dart`, `section_header.dart` (done-state statement). Plus the debts feature widget
`payment_allocation_preview.dart` run in reverse.

**New shared component:** essentially none structural — `ReversePaymentAllocationPreview` is a
**mode flag** on the existing `payment_allocation_preview.dart` (run the allocation rows
backwards, swap «هتتقفل» → «هتتفتح تاني»). That is why B is the cheapest to build.

**Cubit + data-source (the reversal)** — identical shared layer for any variant, verified in current-main:
1. Add `Payment.source` (`'sale'`|`'collection'`) to `debts/model/payment.dart` and map the
   existing `payments.source` column in `_Ledger.statement()` (`debts_local_data_source.dart`) —
   the UI needs it to hide void on `source:'sale'` rows.
2. `DebtsLocalDataSource.voidCollection(int paymentId)` in **one** `db.transaction`: delete
   `paymentAllocations where paymentId`, **then** delete `payments where id` (FK order); return
   the re-opened `saleId`s (mirror of `addCollection` → closed ids).
3. `DebtsRepository.voidCollection` wraps it in `guard()` → `Either<Failure, List<int>>`.
4. A **factory** cubit mirroring `CollectionCubit` (not the stream-watching `StatementCubit`):
   `VoidCollectionCubit(voidRequested / retry)` holding confirm / inProgress / error. The host
   `StatementCubit.watchStatement` re-emits the done statement.

**--p-\* proposals:** none. Brand is fixed; every colour maps to existing `--c-*` (danger
confined to header tile + primary button + after-money; re-open badge = warning amber, the آجل
colour). `color-mix` on tokens only for shadow alpha.

**Schema note (eng decision):** schema v1 has **no** `voidedAt`/soft-delete column. The reversal
above **hard-deletes** the `payments` row + its allocations in one transaction (clean, loses the
record — no audit trail is drawn, per addendum §5). The alternative — add a `voided` flag column
and filter it out of `_Ledger` — keeps the record but is a schema addition. Draw the confirm +
result UI for a clean reversal either way; do **not** build a "voided collections" archive
screen. Invoice numbers are never reused (`sqlite_sequence` stays high).

## New ARB (Egyptian register, quoting existing keys)

| key | value | note |
|---|---|---|
| `collectionVoidTitle` | «إلغاء التحصيل» | title + button, one noun «التحصيل» |
| `owesAfterVoid` | «المتبقي عليه بعد الإلغاء» | mirrors `owesAfterPayment`, danger |
| `reopenHeader` | «الفواتير اللي كان عليها التحصيل ده» | truthful for re-opening **and** growing rows |
| `invoiceReopens` | «هتتفتح تاني» | warning badge on a `paidOff` row |
| `invoiceKeepsOwing` | «يبقى عليها {amount} ج.م» | neutral, on a still-open row |
| `collectionVoided` | «اتلغى تحصيل {amount} ج.م» | snackbar, mirrors `collectionSaved` |
| `collectionVoidedClosedOne` | «· فاتورة {number} اتفتحت تاني» | mirrors `collectionSavedClosedOne` |
| `collectionVoidedClosedMany` | «· {count} فواتير اتفتحوا تاني» | mirrors `collectionSavedClosedMany` |
| `downPaymentNoVoidHint` | «المقدّم بيتلغي مع الفاتورة» | the `source:'sale'` row, no void |

Reused: `retry` «حاول تاني», `genericError` «حصلت مشكلة، حاول تاني», `back` «رجوع» (**never**
`cancel` «إلغاء»), `saleBadgePaidOff` «خالصة».

## Open questions (owner / eng) — ≤5

1. Void **any** collection or only the **latest**? Voiding a non-latest collection re-opens an
   older invoice while later allocations stand.
2. **Hard-delete** the `payments` row vs a **`voided` flag** — v1 has no soft-delete column; a
   hard delete loses the record.
3. Does a void need **extra friction** (typed / second confirm, like backup-restore), or is one
   danger tap enough?
4. Is **true edit-payment** (change amount / re-target invoice) needed, or is **void +
   re-collect** the honest minimal path?
5. May a `source:'sale'` مقدّم ever be voided here, or strictly via **void-sale**? (This surface
   shows it with no void + a hint.)

## Estimated effort: **S**

Pure kit reuse end-to-end — the one "new" widget is a mode flag on the existing preview, and the
reversal is a single-transaction mirror of `addCollection`.
