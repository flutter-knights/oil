# Debts — group summary

Consistency pass over the three winners, and against the anchor group (**products**). Skills:
`design:design-system`, `design:design-critique`. Prior group consolidated = products
(`../products/_summary.md`, `_components.md`); reuse is marked against it below.

## Winners

| surface | winner | family | score | effort |
|---|---|---|---|---|
| debts/debts | a | «دفتر التحصيل» (dense collections ledger) | 32/35 | M |
| debts/statement | a | «دفتر التحصيل» (dense collections ledger) | 32/35 | M |
| debts/collection-sheet | b | «نفس الدفتر، مظبوط» (conservative) | 33/35 | S |

The group mixes families exactly as products did — **A for the two lists** (tab + statement),
**B for the sheet** — and it is coherent for the same reason: the three surfaces share the kit,
not a family. Both lists are a `DividedList` of dense ruled rows under a `SectionCard` money hero;
the sheet is `AppBottomSheet + FormFooter`. They meet only at shared kit pieces (segmented control,
`MoneyText` money frame, `CustomBadge`, `SectionHeader`, `FormFooter`, `AppBottomSheet`), reconciled
below. This mirrors the products pairing (list = A, form/sheet = B), so products and debts read as
one system: two dense-ledger tabs + a conservative input sheet each.

## Coherence with the anchor (products)

| shared element | products (anchor) | debts (this group) | verdict |
|---|---|---|---|
| list/tile anatomy | A `_ProductRow`: 4px leading rail + dense 2-line + trailing ⋮ | A `DebtLedgerRow` / statement `InvoiceLedgerRow`: same feature-local dense 2-line + trailing ⋮ (`app_list_tile` hardcodes `maxLines:2`) | consistent — same rewrite pattern |
| leading 4px rail | health rail: `danger` on shortage/negative (many rows) | `QuietRail`: grey, drawn **only** on `payments.isEmpty` rows (few) | consistent principle (rail only where it separates rows); colour/trigger differ by design — see C4 |
| the loud danger number | `StockPill` (danger-container **fill** + state word) | `MoneyText` danger **ink** (money frame, no fill) | intentional divergence — see C1 |
| segmented control | `CustomSegmentedControl` filter (النشطة/الموقوفة = two populations) | same widget as **sort** toggle (الأعلى مديونية/آخر دفعة = one population) | same component, guard-sanctioned semantic split — see C3 |
| badges | `CustomBadge` outline (mode chip) | same outline variant («بدون تليفون»); plus success «خالصة»/«هتتقفل» | same as products CustomBadge (outline); success tone added |
| money frame | `MoneyText` «ج.م» half-size SemiBold | same, all tiers (xxl hero / md row / sm preview) | same as products |
| section headers | in-card `SectionHeader` (form groups) | `SectionHeader` over `DividedList`s (statement groups) | same widget, two valid placements — see C5 |
| form fields + footer | `CustomNumericInput` + `FormFooter` (sticky save) | same; statement sticky «تسجيل دفعة», collection footer | same as products |
| footer tone | stop-sheet = `warning` (amber) | تأكيد الدفعة / تسجيل دفعة = **default primary** | tone follows semantics — see C2 |
| sheets | `AppBottomSheet` confirm (warning) | `AppBottomSheet` action-menu (row ⋮) + input sheet (collection) | same component, more kinds |
| empty / loading / error | `CustomEmptyView` / kit spinner (no skeleton) / `CustomErrorView` | same three; loading = kit spinner, no skeleton | same as products (conflict #7 carried) |
| app bar | `AppScaffold` + app-bar primary «منتج جديد» | `AppScaffold`, **no** tab CTA; statement = call action | consistent usage — see C6 |
| FAB | none (C lost with it) | none (C lost) | consistent — no FAB in either group |

## Conflicts + resolutions

| # | conflict | resolution |
|---|---|---|
| C1 | **Loud danger number drawn two ways across groups.** products-A puts the hero number in a `StockPill` (danger-container **fill** + a state word «قرب يخلص»); debts-A/statement put it as `MoneyText` danger **ink**, no container. | **Keep the divergence — do not pill debt balances.** A `StockPill` names a *categorical* state; a debt balance is pure money, and every debts row is a debt, so a fill on every row turns the whole list red (debts scope guard: "no red on every row carries no information"). The **money frame** (`MoneyText`, danger ink) is the shared contract; the fill-pill is products-specific to its stock state. No file edit. |
| C2 | **`FormFooter` primary tone.** products stop-sheet ships `primaryTone: warning` (amber); debts تأكيد الدفعة and sticky تسجيل دفعة ship default primary blue. | **Semantic split, both correct.** In debts, `warning`/amber means آجل; success is reserved for the «خالصة» after-row. A stop is semi-destructive → amber; recording a payment is pure-positive progress → **default primary**. `primaryTone` stays an optional param (products added it); debts simply never passes it. |
| C3 | **Segmented control binding.** products binds `CustomSegmentedControl` to two *populations* (active/stopped filter); debts binds the same widget to a *sort* of one population. | **Guard-sanctioned.** `watchDebtors()` is one population (`remaining > 0`); no «خالصين» segment. The widget is reused as-is; the implementer must wire it to a sort mode on `DebtsCubit`, **not** copy products' two-population filter. Documented in `_components.md`. |
| C4 | **4px leading rail semantics.** products rail = `danger` health on many rows; debts `QuietRail` = grey on few rows. | **Same mechanism, different trigger — both legal.** The shared rule is "a rail only where it separates rows." products separates healthy/shortage/negative; debts separates silent debtors (`payments.isEmpty`) from paying ones. Debts rail is **grey `--c-outline` (grey400), never red** — a meaning-carrying grey uses `--c-outline` for 3:1, the same token as statement's darkened-at-0% track (graft #2); a red rail on every (always-in-debt) row would carry no information. |
| C5 | **`SectionHeader` placement.** products uses it *inside* the two `SectionCard`s (form groups); statement uses it *over* `DividedList`s (between the three ledger sections). | **Both valid, no edit.** `section_header.dart` is placement-agnostic. Note the two usages so an implementer does not force statement's three groups into one card. |
| C6 | **App-bar primary action present vs absent.** products list carries an app-bar CTA «منتج جديد»; the debts tab carries none. | **Domain-driven, not a conflict.** There is no "create debtor" action — debtors are created by sales (features/sales), never on the debts tab. `AppScaffold` is the shared contract; the statement app bar carries a call `CustomIconButton` action, the tab carries none. |
| C7 | **Back chevron edge (shared RTL fix, carried from products #6).** | The statement back affordance is **`chevron-right`** on the **right** in RTL (first child of the title row). Already correct in the render; carried as the group rule. |
| C8 | **Hero count weight differs within debts.** debts tab demotes the debtor count to `TS.bold22`; statement graft #4 demotes the open-invoice count to `TS.medium12` (one line). | **Per-surface slot, justified — one `TotalHeroHeader` (§3), count style a parameter.** The tab's count is a bare digit («6»), which `bold22` carries subordinately under the xxl owed hero; the statement's is a wrapping phrase («٣ فواتير مفتوحة»), which must be `medium12` one-line so it never out-weighs the amount at 1.3×. The owed amount is the xxl danger hero on both; the count is subordinate on both. Not a deferral. |
| C9 | **Collection sheet rendered on the wrong (losing) host.** `collection-sheet/variant-b--populated.png` is drawn over **statement-B** chrome — boxed back + boxed phone app-bar icons and a «فاتورتين مفتوحتين» hero — which the statement decision rejected as the products-B boxed-icon trait. Same situation as products conflict #1 (stop sheet on the wrong list). | **The sheet is family-agnostic; re-host it on statement-A.** The shipping host is statement-A: plain `chevron-right` back and the tinted circular `CustomIconButton` phone action, A's dense ledger behind the scrim. The render is illustrative only — no variant file is edited. |
| C10 | **Sibling ledger tabs order the controls differently.** products-A = search bar **then** segmented control; debts-A = segmented control **then** search bar. | **Align to the anchor.** Ship search above the segmented control on both tabs so the two ledger tabs read identically; the debts render shows the reverse (illustrative). (Debts' segment is a sort, products' a population filter, but the vertical order should match.) |

## Open questions for the owner (≤5)

1. **Header term (cross-tab, touches home ARB):** «إجمالي الديون» (06) and «الديون المستحقة» (home) must agree — pick one; changing home's string is a home-feature edit, so flag before shipping.
2. **P0 piaster rounding:** keep `CustomNumericInput(allowDecimal: true)` + «كل المتبقي» filling the exact `remaining` (so a piaster balance can reach «خالصة»), or round the whole ledger to whole pounds? Affects data, not just UI.
3. **New copy keys — confirm the Egyptian register:** `statementSettled` «خالص الحساب» (zero-owed head), warm empty «كله متحصّل، مفيش عميل عليه فلوس دلوقتي», sort labels «الأعلى مديونية»/«آخر دفعة», `paymentAllocation` «{amount} ج.م على فاتورة {number}», open-row meta «دفع {paid} ج.م من {total} ج.م».
4. **⋮ affordance (same as products OQ1):** the trailing glyph is `ellipsis-vertical`; its sheet holds two actions (تسجيل دفعة + اتصال). Keep ⋮ (room to grow) or a payment-specific glyph?
