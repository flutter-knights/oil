# Corrections — group summary

Consistency pass over the three new correction surfaces (debts spec D10), checked against the
already-shipped sales/debts winners **and** the inventory-maintenance confirm/actions patterns.
Skills: `design:design-system`, `design:design-critique`. Scope = current main (#26–#29), read-only —
models + ARB from `/Users/sameh/Documents/flutter_projects/oil/lib`; template/tokens/kit from `$DA`.

All three winners are **family B «نفس السهم، مظبوط»** — the conservative extension that reuses the
shipped kit literally. That is the coherence headline, and it matches inventory-maintenance's four B
winners: across both second-wave groups the kit-faithful family wins every surface, and **no new
structural kit** is introduced. The whole group reduces to: one danger-toned reuse of the shipped
confirm shell, one reverse-run of the collection preview, one additive toggle on the collection sheet.

## Winners

| surface | winner | family | score | effort |
|---|---|---|---|---|
| sales/void-sale | b | «نفس السهم، مظبوط» | 33/35 | M |
| debts/void-payment | b | «نفس السهم، مظبوط» | 31/35 | S |
| debts/choose-invoice | b | «نفس السهم، مظبوط» | 32/35 | S |

Shipped baseline they compose: sales/invoice **c**, sales/sales **a**, debts/statement **a**,
debts/collection-sheet **b**, debts/debts **a**; inventory-maintenance product-actions-sheet **b**,
recount **b** (the danger/warning confirm siblings).

## Coherence (checks against the shipped groups)

- **Tone axis — danger vs warning, settled.** The two voids are **danger-toned** (header tile
  `--c-danger-container`/`--c-danger-ink`, red600 primary, red700 after-money — verified in both
  `variant-b.html`); choose-invoice stays **default-primary blue** (non-destructive). This extends
  inventory-maintenance's **warning-amber** confirm (إيقاف, recount large-delta) into one clean
  two-tier rule: *warning = reversible-hide / caution*, *danger = destructive ledger reversal*. The two
  groups together own the whole confirm spectrum with one shell and two tones.
- **Confirm anatomy — one shell.** Both voids are the shipped confirm archetype (products §6 /
  inventory-maintenance §8): `AppBottomSheet` + `SheetDragHandle` + danger `SheetHeader` +
  `FormFooter(primaryTone: danger)` + ghost. void-sale is the expense-delete confirm run danger;
  void-payment is `payment_allocation_preview.dart` run in reverse inside that same shell.
- **Money frame — identical.** Every amount is `MoneyText` (number then «ج.م», half-size SemiBold,
  Latin digits, grouped) across all three; the re-open deltas read «+{amount} ج.م» ltr-isolated.
- **Invoice/payment rows — reused, three modes.** The open-invoice row (`InvoiceLedgerRow`, debts §7,
  an unbuilt shared prerequisite) appears forward-drill (statement), **selectable** (choose-invoice,
  radio leading), never re-invented; the allocation row (`PaymentAllocationPreview`, debts §13) appears
  forward (collection sheet, directed) and **reversed** (void-payment, +delta + «هتتفتح تاني»).
- **Non-destructive composition.** choose-invoice is a literal additive edit to collection-sheet-B:
  one `CustomSegmentedControl` + selectable rows; `allocate()` and both tables unchanged; the
  «خالصة» after-row stays above the pinned footer at 1.3× (the property collection-sheet-B won on).
- **empty / loading / error.** The voids have no empty state (always a subject); op failure =
  `CustomSnackBar.showError`, sheet kept, nothing written (atomic). choose-invoice's recoverable
  stale-pick is an **amber `CalloutPanel`**, not a snackbar — the correct split (transient write
  failure → snackbar; recoverable inline state → inline panel).

## Conflicts + resolutions

| # | conflict | resolution |
|---|---|---|
| C1 | **Entry on 08.** Addendum §3 says "void from the invoice (08) **footer**"; void-sale-b drew a **third «إلغاء الفاتورة» button in that footer** (`variant-b.html` `.ifoot`, beside واتساب + مشاركة). Current-main `invoice_view.dart:124-133` already fills the footer with **WhatsApp (primary) + Share (ghost)** — no print, no room — so a third, destructive button crowds a share footer. | **Move the void out of the footer** to an **app-bar trailing ⋮ / destructive action** on 08. 08 (you see the whole sale first) is the **canonical** void entry; the host footer stays WhatsApp + Share. |
| C2 | **Entry on 02.** sales-A `_SaleLedgerRow` ends in a chevron and taps to `/invoice` (`sales_view.dart:204`). A void entry needs an affordance. | Optional **trailing ⋮ → row menu** «فتح الفاتورة · إلغاء الفاتورة» (global conflict #6: ⋮ takes the slot, chevron suppressed, tap still → invoice), mirroring the expense-row ⋮ (sales conflict #9) and debts/debts row ⋮→menu. **Never** a bare chevron row that destroys. |
| C3 | **Entry on 07.** Current-main collection rows in سجل الدفعات are **inert** `AppListTile` (no onTap/chevron, `statement_view.dart`). void-payment-b's render puts a **forward chevron** on the row and opens the danger confirm on tap — a navigate glyph over a destructive action, breaking the inventory-maintenance convention (destructive behind ⋮). | The collection row gets a **trailing ⋮ → «إلغاء التحصيل»** (or opens the confirm with **no** chevron). A `source:'sale'` down-payment row shows **no** ⋮ + the hint «المقدّم بيتلغي مع الفاتورة». |
| C4 | **void-sale done-nav.** Decision says "pop to Sales 02", but 08 is reached from 02 (`sales_view:204`), **07** (`statement_view:239`) and after save on 03 (`new_sale_view:85`). Popping to 02 from an 08 opened on the statement strands the user. | **Pop to the caller**; the caller's stream (`SalesCubit` day / `StatementCubit`) re-emits. Never hard-jump to 02. |
| C5 | **Void glyph split.** void-sale's confirm/inProgress/error headers = **trash-2** (e18e, inherited from the expense-delete confirm) but its **blocked** header = **alert-triangle** (e193) — inconsistent even within void-sale; void-payment = **rotate-ccw** (e148). All danger-toned. | Unify **every** void header (both sheets, all states) on **rotate-ccw** — the shopkeeper reads «إلغاء» as an *undo*, whatever the storage does. Reserve **trash-2** for a true record delete (expense). The alert-triangle stays **inside the blocked `CalloutPanel`**, never in the header. |
| C6 | **Footer split (not just the verb).** «سيبها» (void-sale, a 50/50 outlined ghost) vs «رجوع» (void-payment, an intrinsic-width plain-text secondary); primary verb forms differ too — imperative «ألغِ الفاتورة» vs noun «إلغاء التحصيل». | One confirm footer idiom (stop-sheet-B / recount large-delta): **side-by-side 50/50**, ghost + danger primary. Secondary = parallel "leave it" **«سيبها»** (الفاتورة) / **«سيبه»** (التحصيل), gender-correct, retire «رجوع». Primary = **imperative** both: «ألغِ الفاتورة» / «ألغِ التحصيل». |
| C7 | **Reversal-detail + after-balance drawn two ways.** void-sale-B ships **prose-only** (per-line/balance-flip is a gated graft) with its own `voidSaleBalanceBefore/After` keys drawn as a **StockPill pair**; void-payment-B ships an **itemised** reverse-allocation list closed by a danger `SummaryRow` «المتبقي عليه بعد الإلغاء» (`owesAfterVoid`). StockPill is the *stock* signal, so using it for money conflates the two. | **Both voids end in the same danger `SummaryRow` + `owesAfterVoid`** as the after-balance; **drop `voidSaleBalance*`**. `StockPill`/`StockPreview` stays **stock-only** — in void-sale it covers just the per-line restore list (the gated graft), so both voids read itemised. Ship gate unchanged: the restore graft waits on void-sale decision **Q4** (the sealed/loose split, an **eng** gate, not an owner question). |
| C8 | **Snackbar action + lone-ghost footer.** void-sale done needs a snackbar **action** «اعمل فاتورة جديدة» → `/new-sale` (kit has no action slot); the blocked state needs a **lone-ghost** footer (`FormFooter.primaryLabel` is required today). | Additive kit deltas: `CustomSnackBar.action(label, onTap)` + longer duration/offset; `FormFooter.primaryLabel` made optional (or a disabled primary). void-payment **may** mirror the re-enter action with «سجّل دفعة تاني» (owner Q). |
| C9 | **`Payment.source` single source of truth.** void-payment must hide void on `source:'sale'` rows; choose-invoice Q4 flags the same gap. The **column exists** (`payments_table.dart:12`) but the model does not map it. | void-payment **owns** the addition — `Payment.source` + the `_Ledger.statement()` mapping; choose-invoice consumes it. One model change, not two. |
| C10 | **Blocked callout tone breaks the group's own rule.** void-sale-b's blocked `CalloutPanel` («الفاتورة دي عليها تحصيل» → «افتح كشف الحساب») is drawn **danger red**, but the summary's own axis is *danger = destructive, warning = "do Y elsewhere first"*. This callout is the second shape — identical to inventory-maintenance restock's **warning** negative-base callout («المخزون سالب — روح اعمل جرد الأول»), which choose-invoice's decision explicitly warns against painting red. | The blocked callout is **warning amber**, same as restock's negative-base. The **sheet header stays danger** (it still belongs to the void flow); only the "go undo the collection first" panel is warning. |

**Header-tone check (verified in HTML, not the PNG):** both void **confirm** headers resolve to
`--c-danger-container` (red050) + `--c-danger-ink` (red700) — a pale tint by design, not a tone
mismatch. The one real header defect is void-sale's **blocked** state, whose header glyph is an
alert-triangle (e193) rather than the void glyph — folded into C5.

## Open questions for the owner (≤5)

1. **Collected آجل sale** — confirm the **hard block** + undo-collection-first (B's pole, drawn), not a
   force-cascade (A) or a guided numbered undo (C)?
2. **Hard-delete vs `voided` flag** — schema v1 has no soft-delete column; both voids hard-delete in
   one transaction (clean, loses the record). Add a `voided`/`voidedAt` flag (keeps it, filtered out of
   `_Ledger` and sales reads) or accept the hard delete? Invoice numbers are never reused either way.
3. **True edit** — is **void + re-enter** («اعمل فاتورة جديدة» / «سجّل دفعة تاني») the accepted minimal
   path, or is a real sale / payment editor needed later? No line-level editor is drawn.
4. **choose-invoice reach** — single-target (B, drawn) or **split** one collection across several chosen
   invoices (A)? And on the excess: **spill** oldest-first (drawn, keeps «كل المتبقي» meaningful) or
   **cap** at the chosen invoice's remaining?
5. **void-payment reach** — void **any** collection or only the **latest**? Voiding a non-latest
   collection re-opens an older invoice while later allocations stand.
