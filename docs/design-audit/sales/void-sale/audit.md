# sales/void-sale — brief (forward spec, NEW surface)

NEW destructive sheet (`lib/features/sales/view/widgets/void_sale_sheet.dart`). No before image, no code.
Reached from the invoice (08) footer and the sales row (02) ⋮. Danger-toned confirm that honestly reverses
`SalesLocalDataSource.add()`. Scope = current main, read-only.

**Goal:** let the owner undo a mistaken sale — put the stock back, drop the invoice, strip its at-sale
down-payment — with a confirm that names exactly what changes, and a hard block when later collections sit on it.

## Data read — the host `Invoice` is NOT enough (new read needed)
`Invoice` (`sales/model/invoice.dart`) gives `id`, `isDebt`, `total`, `paid`, `lines[]`, but `paid` sums **all**
allocations (`_paid()` ignores `source`), has **no `customerId`**, and `InvoiceLine` has **no `usedOil`/`productId`** —
so it can't decide block, route to the statement, or make the stock bullet conditional. Spec one sales-side read
`SalesLocalDataSource.voidPreview(saleId)` (joins `payment_allocations`→`payments`): returns `collectedAmount`
(`source=='collection'`), `atSaleAmount` (`source=='sale'`), `customerId`, and `takesStock` (any non-`usedOil` line).
It stays in sales over the shared tables (sales never imports debts); the statement is pushed **by path** (`/customer-statement`, `customerId` in `extra`), as home pushes `/profits`. Kit `core/widgets/*` resolves under `oil-design-audit/lib`.

## Ledger effects the void REVERSES (real writes from `add()`)
| `add()` wrote | void undoes | note |
|---|---|---|
| `sales` row | delete row (or set a voided flag) | schema v1 has **no `voidedAt`** — eng Q |
| `sale_lines` (carry `costSnapshot`) | delete every line of `saleId` | — |
| stock `_takeStock` → `products.sealedQty`/`looseMl` | **add the taken qty back** per line | `usedOil` lines took none → skip; running int, may go positive, fine. **Eng note:** a litre line opened sealed containers (`stockAfter` sealed→loose); a naive `looseMl += qty` restores the total but the wrong sealed/loose split |
| `customers` (insert / phone update via `_customerId`) | **kept, not reversed** | the customer record stays |
| `payments(source:'sale')` down-payment (آجل only) | delete that at-sale payment | only exists if آجل & `paidNow>0` |
| `payment_allocations` for that payment→`saleId` | delete that allocation | — |
| **`payment_allocations` from `payments(source:'collection')` on `saleId`** | **NOT reversed → BLOCK** | voiding would orphan collections (see blocked) |

Block test: any `paymentAllocations` on `saleId` whose `payments.source == 'collection'`.

## States
| state | shows |
|---|---|
| **confirm** | danger `SheetHeader` «إلغاء الفاتورة», summary (number, كاش/آجل badge, `MoneyText` total; on آجل also «دفع {paid} من {total}»). Bullets are **conditional**: «الأصناف هتتشال» always; «المخزون هيرجع» hidden when `!takesStock` (all used-oil); «المقدّم يتلغي» only آجل & `atSaleAmount>0`; «الرقم مش هيترجع». Footer: danger «ألغِ الفاتورة» + ghost «سيبها». |
| **blocked** | danger `CalloutPanel` «الفاتورة دي عليها تحصيل» + body (العميل دفع عليها بعد كده؛ ألغِ التحصيل الأول) + action «افتح كشف الحساب» (→ /customer-statement). Confirm button absent/disabled. Cash sales never hit this. |
| **inProgress** | footer spinner (one transaction), buttons disabled. |
| **done** | sheet pops; success `CustomSnackBar` «الفاتورة اتلغت والمخزون رجع». Invoice host (08) pops to 02. Snackbar action «اعمل فاتورة جديدة» → `/new-sale` (void+re-enter — not a line editor). |
| **error** | `DatabaseFailure` → snackbar «محصلش، حاول تاني»; confirm re-enabled, nothing written (atomic). |

## Composed winning components (name + lib path, current-main kit / DA)
- **AppBottomSheet + SheetHeader** `core/widgets/app_bottom_sheet.dart`, `sheet_header.dart` — stop-sheet-B shell (SheetDragHandle, 14px), **danger tone** (red ink/fill), not the stop sheet's amber (addendum §3).
- **FormFooter** `core/widgets/form_footer.dart` — `primaryTone: AppTone.danger`, ghost secondary; nullable-callback disable (invoice-C footer pattern). Primary on the right in RTL.
- **CalloutPanel** `core/widgets/callout_panel.dart` — blocked banner (same pattern as restock's negative-base callout, inventory-maintenance §7).
- **MoneyText** `core/widgets/money_text.dart` + **CustomBadge** `core/widgets/custom_badge.dart` — the voided total + كاش/آجل/خالصة payment badge (sales `_SaleLedgerRow` / statement reuse).
- **InvoiceLine** `sales/model/invoice.dart` (bidi-isolated line list); **CustomSnackBar** `core/widgets/custom_snackbar.dart` (done/error); **AppIcons** `app/theme/app_icons.dart` → `trash-2` (`e18e`, sales already proposes it, renders; `ban` is not in `icons.md`).
- Entry glue: invoice-C `FormFooter` (08) gains a danger «إلغاء الفاتورة» action; sales-A `_SaleLedgerRow` ⋮ opens this sheet.

## Key interaction choices
- **Block, don't cascade** a collected آجل invoice — undoing collections silently would misstate other invoices. Route the owner to the statement to void the collection first (sibling `void-payment` re-opens those invoices).
- **Confirm anatomy:** read-only summary on top (what's being destroyed), consequence bullets, then the danger footer — no reason field, no audit log (schema holds none; `no-over-engineering-in-oil`).
- **Edit = void + re-enter** (done-state follow-on, no line editor); **single, not split** — a void covers the **whole invoice**, no partial/line void (addendum §5).
- One sheet, two triggers (08 footer, 02 ⋮) → **one result**, mirroring the actions-sheet rule.
- **No hard-delete archive screen.** Invoice number is retired (backup keeps `sqlite_sequence` high); if the confirm shows it, say «الرقم مش هيترجع».

## Proposed ARB (Egyptian register; quote/extend existing keys)
The existing `cancel`=«إلغاء» collides with the void verb in the same footer, so the dismiss is new `voidSaleKeep`=«سيبها». New: `voidSaleTitle`=«إلغاء الفاتورة»,
`voidSaleBody`=«هتتشال الأصناف، المخزون يرجع زي ما كان، والمقدّم يتلغي», `voidSaleConfirm`=«ألغِ الفاتورة»,
`voidSaleBlockedTitle`=«الفاتورة دي عليها تحصيل», `voidSaleBlockedBody`=«العميل دفع عليها بعد كده. ألغِ التحصيل الأول من كشف حسابه»,
`voidSaleOpenStatement`=«افتح كشف الحساب», `voidSaleDone`=«الفاتورة اتلغت والمخزون رجع», `voidSaleError`=«محصلش، حاول تاني»,
`voidSaleReenter`=«اعمل فاتورة جديدة». Keeps `saleBadgeCash/Debt/PaidOff`, `invoiceTitle`, `MoneyText`.

## Open questions for owner/eng (≤5)
1. Collected آجل invoice: **block + undo-collection-first** (recommended) vs force-cascade the collections? 
2. **Hard-delete vs `voidedAt` flag** — v1 has no soft-delete column; add one, or delete in one transaction?
3. Is **true line-level edit** ever needed, or is void+re-enter the accepted minimal path?
4. **Single vs split:** confirm the void is whole-invoice only — no partial/line void now or later?
5. After a void, **land on 02** (default) or push an empty `/new-sale` for immediate re-entry?

Skills used: design:ux-copy.
