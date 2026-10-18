# Debts — variant directions (a, b, c)

Three families for `debts/debts`, `debts/statement`, `debts/collection-sheet`. Brand fixed, light-only,
so families differ by **information architecture and interaction** — density, grouping, the primary object,
where تحصيل lives — never colour or font. All Flutter / M3 + oil-kit; the 5 tabs, routes and the sheet stay.
Anchor group = **products**: reuse its decided kit (dense `AppListTile` rows, leading status rail, trailing ⋮
→ `showAppBottomSheet`, `AppScaffold` + app-bar primary, `AppSearchBar`, `CustomSegmentedControl`, `SectionCard`
+ `FormFooter`, `CustomBadge`/`MoneyText` money frame, kit spinner / `CustomEmptyView` / `CustomErrorView`).

Skills: `frontend-design:frontend-design` (plan → review-against-brief, in each `iter-x.md`), `design:ux-copy`.

## Scope guards (any variant that breaks one is invalid)
- **No per-invoice «تسجيل دفعة» and no invoice picker** — allocation stays automatic, oldest-first (spec D10;
  the Figma per-card button is stale per the audit). No voiding/editing payments (D10).
- **تحصيل stays a bottom sheet** (brief rule 10) — a family may restructure *inside* the sheet, never make it inline/a route.
- **No «خالصين» segment** — `watchDebtors` filters `remaining > 0` (one population only). A **sort toggle** on
  `CustomSegmentedControl` (الأعلى مديونية / آخر دفعة) uses existing data and is allowed; the النشطة/الموقوفة two-set
  pattern is not.
- **No red rail on every debtor row** — every row is a debt, so red carries no information. A rail only earns its
  place where it separates rows (e.g. «لسه مفيش دفعات» from `payments.isEmpty`; on 07, 0%-paid vs part-paid).
- Row ⋮ is **existing actions only** — اتصال (when `customer.phone != null`) and تسجيل دفعة. Both are data-backed:
  each list `Statement` already carries `.open` + `.payments`, so the sheet opens from the row.

## Baseline — every family fixes these (family tables carry only what's distinct)
- **P0 piasters (collection-sheet):** the field is `CustomNumericInput(allowDecimal: true)` and «كل المتبقي» fills
  the exact `remaining` (not `piasters ~/ 100`), so a piaster-carrying balance can reach «خالصة». *Owner Q: round the
  ledger to whole pounds instead?*
- **One header term across both tabs** — «إجمالي الديون» (06) and «الديون المستحقة» (home) must agree. *Touches home ARB — flag.*
- **Zero-owed state** (shared 07 / 07b): never a red «0 ج.م»; show success «خالصة» (`saleBadgePaidOff`) or a new
  «خالص الحساب» key *(new copy)*.
- **Money frame everywhere** (one convention/screen): chips, `allocationSubtitle`, «يفضل», and the invoice tiles all
  go through `MoneyText` 22/11 — not bare `AppFormat.money`.
- **Debtor meta line:** «آخر دفعة {day}» (arb:462) / fallback «لسه مفيش دفعات» (arb:485), in the `AppListTile.meta` slot.
- **Phone grouped 3-4-4** at display only (`010 1234 5678`); keep stored raw, `bdi`-isolated.
- **Copy:** `paymentSingleAllocation` → «على فاتورة {number}». Paid-off rows get a chevron.
- **Live validation:** «أكبر من المتبقي عليه» shows as you type and the allocation preview stays visible (today it vanishes).
- **Busy:** chips dim while saving. **Loading:** kit spinner, no skeleton (products conflict #7).
- **تأكيد الدفعة tone = default primary**, *not* products' amber — in debts, `warning` means آجل; success tone is only
  the «خالصة» after-row. (Deviation from products' stop-sheet justified: different semantics.)

---

## Family A — «دفتر التحصيل» (dense collections ledger · fastest for a busy counter)

**Thesis.** The tab is a collections worklist, not a browse list. Tightest readable rows, the balance owed is the
loudest signal, and the owner can collect without first opening the statement. The header leads with total owed as
the hero; the count is context. On 07 each invoice collapses from three equal tiles to one ruled line with the
remaining dominant. 07b is compact — field + a single preset row + a ruled allocation. Density beats whitespace;
one tap to every action.

**Component vocabulary**
- **TotalHeroHeader → `SectionCard` + `MoneyText`** — total owed `MoneySize.xxl`, count demoted to `TS.bold22`.
- **DebtLedgerRow → `AppListTile`** — two-line dense row: balance (danger ink) leads, phone (grouped) + «آخر دفعة» meta.
- **QuietRail → `AppListTile` leading 4px rail** — drawn **only** on «لسه مفيش دفعات» rows (data-backed, separates rows).
- **RowCollectMenu → trailing `CustomIconButton` ⋮ → `showAppBottomSheet`** — تسجيل دفعة / اتصال, opened from the row.
- **SortToggle → `CustomSegmentedControl`** — الأعلى مديونية / آخر دفعة (replaces the static sort note).
- **InvoiceLedgerRow → `DividedList` + `AppListTile`** — 07's open invoices as ruled lines (id·date, remaining dominant, thin % track), not stacked cards.
- **CompactAllocation → `SummaryRow` + ruled rows** — 07b allocation preview as tight lines in the money frame.

| surface | distinct treatment |
|---|---|
| `debts/debts` | Dense ruled `DebtLedgerRow`s; TotalHeroHeader (total hero, count demoted); SortToggle replaces the sort note; trailing ⋮ opens the collect/call sheet straight from the list (skips the statement). QuietRail marks silent debtors. |
| `debts/statement` | Open invoices become an InvoiceLedger (`DividedList`), one ruled line each with remaining dominant and a thin % track — no three-tile cards; paid-off + payments stay ruled lists; «تسجيل دفعة» sticky; money frame throughout. |
| `debts/collection-sheet` | Compact: amount field + one preset-chip row (money frame), CompactAllocation ruled rows, after-balance success «خالصة» at zero, live over-balance validation. |

---

## Family B — «نفس الدفتر، مظبوط» (conservative evolution · lowest risk)

**Thesis.** Today's debts tab and statement, corrected — not rethought. Keep the `AppScaffold`, the header
`SectionCard`, the white-card `DebtorTile` list, the statement's `DeferredInvoiceCard`s and the sheet exactly where
they are; spend the whole budget closing the audit's P1/P2s with the existing kit. Every change is additive to what
is already on screen — the fastest ship with the least behavioural surprise.

**Component vocabulary**
- **TotalFirstHeader → `SectionCard` + `MoneyText`** — raise total to `MoneySize.xxl`, demote count to `TS.bold22`.
- **LastActivityMeta → `AppListTile.meta`** — «آخر دفعة {day}» / «لسه مفيش دفعات».
- **GroupedPhone → `debt_text`** — phone 3-4-4 at display.
- **FramedInvoiceTile → `MetricTile(money:)`** — the three invoice tiles show «ج.م» once via the frame.
- **DominantRemaining → `MetricTile(style: tinted, tone: danger)`** — remaining tile emphasised; total + paid demoted.
- **SettledState → `CustomEmptyView` / `CalloutPanel`** — zero-owed «خالص الحساب» (success), no red zero.
- **FramedAllocation → `payment_allocation_preview`** — money frame + toned/bordered container; «يفضل» neutral.

| surface | distinct treatment |
|---|---|
| `debts/debts` | Keep the card list + header; TotalFirstHeader, LastActivityMeta, GroupedPhone; optional warm empty line. Nothing structural moves. |
| `debts/statement` | Keep the three cards/sections; feed invoice tiles `MetricTile(money:)` so «ج.م» shows once; DominantRemaining (tinted danger) with total/paid demoted; SettledState zero-owed; chevron on paid-off rows; «على فاتورة {number}»; darker 0% track. |
| `debts/collection-sheet` | Keep the sheet shape; one money convention (frame); live `fieldAboveRemaining` keeping the preview; after==0 success «خالصة»; toned/bordered preview; calmer neutral «يفضل»; chips dim while busy. |

---

## Family C — «كشف واحد» (bolder rethink · the statement as one running ledger)

**Thesis.** Make the customer statement the primary object and tell one story: what happened and what's left.
Instead of three stacked sections (open / paid-off / payments), 07 becomes **one chronological ledger** — invoices
and payments interleaved by `createdAt` with a running balance computed from `allocations` — so the owner reads the
relationship top to bottom and lands on the remaining total. The debts tab leads the owner to *who to chase* with a
sort/scope the list already supports; تحصيل moves to a sticky bar (off the cards). Boldness spent on one thing — the
unified ledger — everything else stays quiet. No FAB (products C lost with one; the scope-note «تحصيل» FAB isn't in code).

**Component vocabulary**
- **AgingHeader → `SectionCard` + `MoneyText`** — total owed hero + a quiet context line «{n} عميل ساكت» from `lastPaymentAt`.
- **ScopeSort → `CustomSegmentedControl`** — الأعلى مديونية / آخر دفعة (sort only; no second population invented).
- **TapToStatementRow → `AppListTile`** — plain tap into the ledger; no inline ⋮ (collection happens in the statement).
- **RunningLedger → `DividedList` + `AppListTile`** — 07 interleaves invoices (+balance) and payments (−balance) by
  date, each line showing the running remaining; replaces the three separate sections.
- **StickyCollectBar → `FormFooter`** — a sticky «تسجيل دفعة» on 07 (actions leave the cards), hidden at zero.
- **SettledLedger → `CalloutPanel` (success)** — zero-owed head «خالص الحساب» above the closed ledger.
- **AmountFirstSheet → `AppBottomSheet` + `ChoiceChips`** — 07b restructured amount-first: big field, prominent
  «كل المتبقي», then the auto allocation shown as «بتتقفل الفواتير دي» (still automatic, oldest-first).

| surface | distinct treatment |
|---|---|
| `debts/debts` | AgingHeader surfaces silent debtors; ScopeSort toggle over one list; TapToStatementRow (no inline action — collection is in the statement). |
| `debts/statement` | RunningLedger — one date-ordered list interleaving invoices and payments with a running balance, replacing open/paid-off/payments sections; StickyCollectBar replaces the in-card button; SettledLedger at zero. |
| `debts/collection-sheet` | AmountFirstSheet — amount field first with a prominent «كل المتبقي», live validation, the automatic oldest-first split reframed as «بتتقفل الفواتير دي», after-balance success «خالصة» at zero. |
