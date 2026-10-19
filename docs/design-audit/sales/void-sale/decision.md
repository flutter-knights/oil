# sales/void-sale — decision

New surface (corrections group): undo a mistaken sale. A danger-toned confirm sheet over the
invoice (08) host; the collected-آجل case is the owner decision the frame settles.

## Rubric

UX judge scores hierarchy/brand/rtl/a11y/density; Flutter judge scores flutter_cost/perf (5 = cheapest / safest).

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| a | 3 | 3 | 4 | 4 | 3 | 2 | 2 | **21** |
| b | 4 | 5 | 5 | 5 | 4 | 5 | 5 | **33** |
| c | 5 | 4 | 5 | 4 | 4 | 3 | 4 | **29** |

**Winner:** variant-b

## Justification

B wins on total (33/35) and on both judges' balance: the Flutter judge recommends it outright, and
the UX judge — who narrowly prefers C on the surface's stated goal — calls B "an extremely close,
lower-risk runner-up." B is the only variant that reuses the shipped expense-delete confirm verbatim
(AppBottomSheet + danger SheetHeader trash-2 + FormFooter with the shipped danger-primary-on-the-right
order), hard-blocks the collected-invoice case by routing to /customer-statement (audit.md's recommended
pole — block, don't cascade), and expresses the reversal as one atomic transaction with no cross-feature
allocation math. Cheapest to build, safest at runtime, most brand-consistent. A loses: its force-cascade
blocked state mass-reverses collections across other invoices in one tap — out of audit.md's spec and the
addendum's two poles, the least-safe handling of the most dangerous case.

**Graft from C (runner-up):** B's confirm collapses every consequence into one prose line,
under-delivering the surface's goal — "name exactly what changes." Graft C's per-line
**before→after StockPreview** (`دلوقتي → بعد الإلغاء`, dir=ltr tracks) and its آجل **balance-flip**
line (`عليه 5,600 → عليه 3,600`, both pills danger while still owed) into B's confirm **beside** the
baseline prose line, not replacing it. The graft is **additive and gated**: B's `voidSaleBody*` line
ships first; the balance-flip and restore rows are added once the sealed/loose restore rule (Q4) and
`voidPreview` scope (Q5) settle, so the undecided litre-line split never blocks the winner's ship path.

## Flutter mapping (winner, with the C graft)

Kit paths under `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets`;
model + ARB read read-only from current main (`/Users/sameh/Documents/flutter_projects/oil/lib`).
Kit fact: `SheetHeader` and `SheetDragHandle` are defined **in** `app_bottom_sheet.dart` (no
`sheet_header.dart`). `FormFooter.primaryTone` exists in **current main** (`form_footer.dart:18`) but
NOT in the DA snapshot — it is the products §4 proposed delta (stop-sheet-B relies on it); carry it
forward. `primaryLabel` is required (current main `form_footer.dart:24`, field at `:10`) — the blocked
state's lone-ghost footer needs `primaryLabel` made optional (or a disabled primary).

### Widget tree
```
showAppBottomSheet(tone: danger)  →  AppBottomSheet
├ SheetDragHandle
├ SheetHeader(icon: trash-2, tone: danger, title «إلغاء الفاتورة», subtitle: number + customer)
└ confirm body (Column):
    ├ subject Row  — فاتورة {id} · CustomBadge(saleBadge*) · MoneyText(total, xl)
    │                 آجل → salePaidLine «مدفوع {paid} · باقي {remaining}»
    ├ [GRAFT] آجل balance-flip: StockPreview-style «عليه 5,600 → عليه 3,600» (two danger pills, arrowDown)
    ├ [GRAFT] per-line stock restore: one neutral CustomBadge diff «يرجع {qty}» per non-usedOil line
    │         (dir=ltr track), used-oil lines omitted
    ├ conditional note: «الرقم {id} مش هيترجع» (+ «المقدّم يتلغي» when a down-payment exists)
    └ FormFooter(primaryTone: danger «ألغِ الفاتورة», onSecondary ghost «سيبها»)

blocked (collected آجل)  →  AppBottomSheet
├ SheetHeader(danger, trash-2)
├ CalloutPanel(tone: danger, title «الفاتورة دي عليها تحصيل»,
│   actions: «افتح كشف الحساب» → Navigator /customer-statement (extra: customerId))
└ lone ghost «سيبها»  (no danger primary; primaryLabel made optional)

inProgress → FormFooter(isLoading: true) spinner, both buttons disabled, scrim, no dismiss
done       → pop to Sales (02); CustomSnackBar.showSuccess + action «اعمل فاتورة جديدة» → /new-sale
error      → sheet stays up; CustomSnackBar.showError (genericError); footer re-enabled (atomic, nothing written)
```
Hosts: confirm/blocked/inProgress/error over a **dimmed invoice-08**; done over **Sales 02**.

### Existing kit to reuse (`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets/`)
- `app_bottom_sheet.dart` — `showAppBottomSheet`, `AppBottomSheet`, `SheetHeader`, `SheetDragHandle`
- `form_footer.dart` — danger primary + ghost secondary (`primaryTone` via the products §4 proposal)
- `callout_panel.dart` — the blocked danger panel + its action slot
- `money_text.dart` — the total and the balance-flip amounts
- `custom_badge.dart` — the sale-mode badge, and the neutral per-line restore diff
- `custom_snackbar.dart` — done/error feedback
- `custom_elevated_button.dart` — the blocked lone ghost
- `StockPill` / StockPreview idiom (inventory-maintenance) — the per-line restore + balance-flip pills

### New shared components
- **Before→after StockPreview row + balance-flip pills** — promoted from inventory-maintenance,
  reused here. Neutral «يرجع {n}» diff badge; no new green tone (StockPill stays low/negative/ok).
- No new structural kit otherwise — B's shell is the shipped expense-delete sheet.

### Cubit + data-source transaction (the reversal)
- **New read** `SalesLocalDataSource.voidPreview(int saleId)` → `VoidPreview`: one join
  `payment_allocations → payments` over the shared tables (sales never imports debts). Returns
  `{collectedAmount (source=='collection'), atSaleAmount (source=='sale'), customerId, takesStock}`
  plus — for the graft — per-line `{productId, usedOil, qty, countsBottles, currentSealedQty,
  currentLooseMl}` and `customerRemaining`. `SalesRepository.voidPreview` wraps it in
  `guard() → Either<Failure, VoidPreview>`.
- **New write** `SalesRepository.voidSale(id)` → `guard(() => local.voidSale(id))`.
  `SalesLocalDataSource.voidSale` runs ONE `db.transaction`: (1) re-check the collection block
  **inside** the txn — the guard belongs in the write, not only the UI; (2) restore stock per
  non-usedOil line (running int, may go positive — fine; the sealed/loose split for a litre line is
  the open eng note); (3) delete the `source:'sale'` payment + its `paymentAllocations` row;
  (4) delete the `sale_lines`; (5) delete (or flag — schema note below) the `sales` row. Atomic → the
  error state writes nothing.
- **New Cubit** `VoidSaleCubit(SalesRepository)`, states loading(preview)/confirm/blocked/inProgress/
  done/error (sealed, each extends Equatable; `inProgress` before every outcome). The host awaits
  `load()` **before** `showAppBottomSheet`, or the sheet reserves a spinner for the async preview.
  Navigation/snackbars live in the view's `BlocListener`, not the Cubit.

### `--p-*` proposals
None. B is token-faithful (`--c-*` only). The only shipped-kit deltas are code, not colour:
- `CustomSnackBar` needs an additive `action(label, onTap)` param + a longer duration (and a
  bottom-offset) for the done «اعمل فاتورة جديدة» — it has no action slot today.
- `FormFooter.primaryLabel` made optional (or a disabled primary) for the blocked lone-ghost footer.
- `AppIcons`: add `trash-2` (confirm header) and `file-text` (blocked «افتح كشف الحساب»); both Lucide.

### Schema note (hard-delete vs voided flag)
Schema v1 has **no** `voidedAt`/soft-delete column. The confirm + result UI are designed for a clean
reversal; whether `voidSale` **hard-deletes** in one transaction or sets a new `voidedAt` flag is a
data/eng decision. Invoice numbers are never reused (`sqlite_sequence` stays high) — a voided id is
retired, which the confirm states («الرقم {id} مش هيترجع»). Do not build a "voided sales" archive.

## New ARB copy (Egyptian register)

| key | text |
|---|---|
| `voidSaleTitle` | إلغاء الفاتورة |
| `voidSaleConfirm` | ألغِ الفاتورة |
| `voidSaleKeep` | سيبها |
| `voidSaleBody` | هتتشال الأصناف، المخزون يرجع زي ما كان، والمقدّم يتلغي. |
| `voidSaleBodyStock` | هتتشال الأصناف والمخزون يرجع زي ما كان. |
| `voidSaleBodyPaid` | هتتشال الأصناف والمقدّم يتلغي — المخزون مايتأثرش. |
| `voidSaleBodyLines` | هتتشال الأصناف بس — المخزون مايتأثرش. |
| `voidSaleNumberRetired` | الرقم {id} مش هيترجع |
| `voidSaleBalanceBefore` | عليه قبل |
| `voidSaleBalanceAfter` | عليه بعد الإلغاء |
| `voidSaleLineReturns` | يرجع {qty} |
| `voidSaleBlockedTitle` | الفاتورة دي عليها تحصيل |
| `voidSaleBlockedBody` | لازم تلغي التحصيل الأول قبل ما تلغي الفاتورة. |
| `voidSaleOpenStatement` | افتح كشف الحساب |
| `voidSaleDone` | الفاتورة اتلغت والمخزون رجع |
| `voidSaleDoneNoStock` | الفاتورة اتلغت |
| `voidSaleReenter` | اعمل فاتورة جديدة |

Reuse `saleBadgeCash/Debt/Partial` (and `saleBadgePaidOff`), `salePaidLine`
(«مدفوع {paid} · باقي {remaining}»), `invoiceTitle` («فاتورة {number}»), `genericError`
(«حصلت مشكلة، حاول تاني»). No `voidSale*` key exists in current main yet. The `voidSaleBody*` matrix is one key per case —
never concatenated fragments; render the full `voidSaleBody` for an آجل stock sale with a down-payment.

## Open questions (owner / eng, ≤5)
1. **Collected آجل invoice** — confirm the hard block + undo-collection-first (B's pole), not a
   force-cascade (A) or guided numbered undo (C)?
2. **Hard-delete vs `voidedAt` flag** — v1 has no soft-delete column; which does `voidSale` do?
3. **True line-level edit** — is void + re-enter the accepted minimal path, or is a real sale editor needed later?
4. **Sealed/loose restore split** — a litre line may have opened sealed containers; a naive
   `looseMl += qty` restores the total but the wrong split. Settle the rule before the balance-flip
   graft ships exact numbers.
5. **voidPreview scope** — add `customerRemaining` + per-line current stock (needed for the graft's
   balance-flip and restore pills), or keep the aggregate flag and drop the per-line view?

## Estimated effort: **M**
B's shell is S–M (shipped expense-delete confirm + hard block, single-transaction `voidSale`, no
cascade). The C graft (per-line StockPreview + balance-flip + the richer `voidPreview`) lifts it to M,
gated on Q4's restore rule.
