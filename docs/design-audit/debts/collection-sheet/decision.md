# debts/collection-sheet — decision

UX judge scores hierarchy/brand/rtl/a11y/density; Flutter judge scores flutter_cost/perf.

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| a | 3 | 5 | 5 | 3 | 5 | 5 | 5 | 31 |
| b | 4 | 5 | 5 | 5 | 4 | 5 | 5 | **33** |
| c | 5 | 3 | 5 | 5 | 4 | 3 | 5 | 30 |

**Winner:** variant-b

## Justification

B «نفس الدفتر، مظبوط» takes the top total and both judges' recommendation. It is the conservative
evolution of the as-built collection sheet: it keeps the existing widget tree and spends the whole
budget closing the audit's P0/P1/P2 additively, so it is the cheapest to ship and the most
kit-faithful. It is the only variant whose «خالصة» success after-row — the whole point of the P1#2
red-zero fix — stays visible above the footer at 1.3×, where A buries it below the fold. Its
per-invoice closing badges use the real kit `CustomBadge` and handle the routine partial-payment case
transparently («يفضل {amount}»), which C drops. It matches the products anchor, which chose family B
for both its sheet and form surfaces, so B is the consistent idiom for a field+footer sheet. A is out
on a real logic flaw (its confirm stays enabled during an over-balance edit while the preview reflects
a stale last-valid amount); C has the best hierarchy but pays with an off-scale 36px hero, a bespoke
full-width toggle, and a reframed allocation header that is wrong for partial payments.

**Graft from a runner-up:** take C's amount-first emphasis in spirit — give B's amount field a touch
more visual weight (the common action is "collect all") — but keep it within the kit's `emphasized`
(TS.bold22, 22px) cap rather than C's bespoke 36px hero.

## Flutter mapping (winner — variant B)

Opens via `showAppBottomSheet<CollectionOutcome>` (`lib/core/widgets/app_bottom_sheet.dart`) over the
dimmed customer statement (07); the scrim + statement are the host, not re-implemented.

```
AppBottomSheet(title «تسجيل دفعة», subtitle «{name} · عليه {amount} ج.م», icon: AppIcons.handCoins)
 └ Column(spacing s10/s12)
    ├ CustomNumericInput(label المبلغ, allowDecimal: true, suffix ج.م, errorText)   custom_numeric_input.dart
    ├ ChoiceChips(كل المتبقي + 500 + 1,000, framed money labels)                     choice_chips.dart
    ├ PaymentAllocationPreview (unchanged shape; add 1px --c-outline-variant border) features/debts/view/widgets/payment_allocation_preview.dart
    │     rows: AppListTile; trailing Column = MoneyText.sm + CustomBadge «هتتقفل» / Text «يفضل {amount}»
    └ SummaryRow(المتبقي عليه بعد الدفعة) — success «خالصة» at 0 / danger money otherwise  summary_row.dart
 footer: FormFooter(decorated: false, onPrimary: state.error == null ? submit : null)   form_footer.dart
```

Reuse as-is (all under `lib/core/widgets/` unless noted): `AppBottomSheet`, `SheetHeader`,
`MoneyText` (`money_text.dart`), `AppListTile` (`app_list_tile.dart`), `CustomBadge` success
(`custom_badge.dart`), `SummaryRow` (`summary_row.dart`), `CustomElevatedButton`, `FormFooter`.

Shared kit/cubit changes the winner needs (not B-specific — any winner needs them):
- `ChoiceChips` must accept a **widget** label so a chip can carry the «ج.م» money frame (today it takes `List<(T,String)>`).
- `SummaryRow` needs an optional amount / trailing-override slot so it can show «خالصة» instead of a «0 ج.م» at settlement.
- `CollectionCubit.amountChanged` must keep the last-valid `value`/`allocations` and only set `error` (today it nulls them, so the preview vanishes on an over-balance edit). The kept preview is a reference, not a pending payment.
- «كل المتبقي» fills the **exact** `remaining`, not `piasters ~/ 100`; the field is `allowDecimal: true` (P0 — per-ml balances carry piasters). Owner decision still open: round the ledger to whole pounds instead.
- `FormFooter` already has `primaryIcon` and disables via `onPrimary: null` — "no icon slot" / "disabled is a kit gap" were builder over-claims; disabled-on-error is a call-site concern.

New AppIcons glyph: `hand-coins` (e5b8, Lucide, vendored) for the sheet header — add to `lib/app/theme/app_icons.dart`.

No `--p-*` proposals needed (all colours map to existing `--c-*`).

Shared gap to close on the winner (every variant missed it): the inventory lists `loading`/`error`
states; all three drew only `populated` + `validation`. Draw the `isBusy` save (loading) and failure
(error) states, including the specified chip-dimming-while-busy.

## Estimated effort

**S** — additive edits to the existing collection sheet widget tree plus the shared cubit/kit
changes above; no bespoke component.
