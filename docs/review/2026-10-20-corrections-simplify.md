# Corrections — simplify

Target: `main...corrections` (after the code review) · Pass: `/simplify` (reuse, simplification,
efficiency, altitude agents) · Date: 2026-10-20

Findings from the four agents, deduplicated by mechanism.

## Applied

| # | angle | change |
|---|---|---|
| 1 | altitude, efficiency, reuse | **Sheets that must not close mid-write.** A drag calls `Navigator.pop` directly, past `PopScope`, so 08 used to reload (spinner, PDF rebuilt) after every unanswered close. The kit's `showAppBottomSheet` now takes `enableDrag`; both void sheets pass `false` and keep `PopScope(canPop: !isBusy)`, and 08 goes back to `if (voided != true) return` — no reload at all. |
| 2 | simplification, altitude | `VoidSaleCubit.confirm(id)` replaces the private `_saleId`; the duplicate loading emit and the `loading`/`ready` split collapse into `idle`; `copyWith(preview:)` dropped. |
| 3 | efficiency | `voidPreview` no longer reads the customer (both callers have the name): `VoidPreview(hasCollections, reopens)`, and `showVoidSaleSheet` takes `customerName`. |
| 4 | simplification, efficiency | `voidSale` voids its payments in one `UPDATE … WHERE id IN (SELECT payment_id …)`. |
| 5 | altitude, simplification | `SaleBadge.voided` joins the existing badge mapping, so the tile's ternary is one more switch arm; whether a row can be voided is decided by the caller on 02, as on 07. |
| 6 | altitude, simplification | Choose mode lives in `CollectionState` (`choosing`, `needsPick`): `submit` itself refuses an un-picked invoice, the View's `_choosing` flag and `setState` are gone, `target` is gone (`ceiling` looks the invoice up), and the chips call `cubit.chooseInvoice` directly. |
| 7 | simplification | `Statement.reopenedBy` maps only `open` invoices (a paid-off one is absent from it, so it re-opens) and reads each remaining once. |
| 8 | reuse | The void-collection rows are `MergeSemantics(AppListTile)` under a `SectionHeader` in a `DividedList` (one screen-reader stop per row, kit wrapping); the subtitle is the row's own `PaymentText.title` («200 ج.م · 15 سبتمبر»), not a hand-built currency string. |
| 9 | simplification | 08 reads one `live` invoice for both the void action and the send footer. |
| 10 | reuse (tests) | `markSaleVoided`, `markPaymentVoided` and `insertPayment` moved to `test/support/sales.dart`; `pdfTextCount` to `test/support/pdf.dart`, replacing five copies. |

## Skipped

- **Inline `_PaymentRow` on 07** — a nested `MergeSemantics` around a tappable `AppListTile` emptied the
  row's label in an earlier run; the widget exists to merge only when the row is not tappable.
- **Additive stock UPDATEs in `voidSale` without a read** — would split `_takeStock`/`_restoreStock` again
  after the review joined them in `_moveStock`; voids are rare.
- **A live-only `Statement.payments` with a separate history list** — a broader model change for a reader
  that does not exist; `paymentsOldestFirst` and `lastPaymentAt` already filter.
- **Pre-select the oldest invoice in choose mode** — would remove `needsPick`, but changes the designed
  "wait for a pick" behaviour.

New tests: `SaleBadge.voided`, `submit` refusing an un-picked choose mode, the kit's `enableDrag`, the void
sheet's `enableDrag: false` on 08, and a voided 02 row without a long-press. `flutter analyze` clean; full
suite green (1742).
