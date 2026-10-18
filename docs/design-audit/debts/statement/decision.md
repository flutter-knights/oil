# debts/statement — decision

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| a «دفتر التحصيل» | 4 | 5 | 5 | 4 | 5 | 4 | 5 | **32** |
| b «نفس الدفتر، مظبوط» | 4 | 4 | 5 | 5 | 3 | 5 | 5 | 31 |
| c «كشف واحد» | 4 | 4 | 5 | 4 | 4 | 2 | 4 | 27 |

UX judge scored hierarchy/brand/rtl/a11y/density; Flutter judge scored flutter_cost/perf.

**Winner:** variant-a

## Justification

A is the dense collections ledger — the same «دفتر الجرد» family that won products/products — carried
faithfully to the statement, which is itself a list-of-invoices-and-payments screen. That cross-screen
consistency plus the brief's Operate-mode north star (density and scan-speed beat decoration for a busy
counter) is the decisive edge. A leads the hero with the owed amount, collapses open invoices from three
equal tiles to ruled rows with المتبقي dominant + a thin % track, and closes the whole audit backlog
(P1#1 money frame, P1#2 zero-owed success «خالص الحساب», P1#3 remaining-dominant, P2#4/5/6, P2#7 at 1.3×).
B ties on the scorecard's spirit (strongest hero hierarchy, full state coverage, cheapest build) but is
the least dense — its fat three-tile open cards keep the exact bulk the audit flagged — and its boxed
app-bar icons reproduce the rejected products-B trait. C is a genuinely elegant unified running ledger
but is third on merit: highest Flutter cost (new merged chronological cubit list + running-balance fold +
new widget/icon/copy) and a correctness risk the builder itself flags — a wrong debit basis would silently
misstate the debt, unacceptable on a money screen.

**Graft from runners-up (all cheap, mandatory):**
1. Add the kit error view — A's one missing, reachable state (`StatementError` is live at
   `statement_view.dart:63-68`). Lift B's `CustomErrorView` section verbatim.
2. Adopt B's darkened-at-0% track (`value==0 ? outline : null`) instead of A's hide-at-0% so row rhythm
   stays consistent while still clearing 3:1.
3. Restore `DebtInvoice.plate` on the OPEN-invoice meta line — real data, the key identifier for ورشة
   customers (rule 10). A dropped it from open rows.
4. Demote the hero count to `TS.medium12` and keep it one line so it never out-weighs the owed amount at
   1.3× (it currently competes / wraps).

## Flutter mapping (winner A «دفتر التحصيل»)

Effort **M** — no cubit or model change; `StatementCubit` already exposes the three lists (open /
paid-off / payments) this tree consumes.

Widget tree:
```
AppScaffold(title: customer.name, subtitle: isolate(phone), actions: [CustomIconButton phone])
  body switch:
    StatementLoading => CircularProgressIndicator
    StatementError   => ScrollableCenter(CustomErrorView)        // GRAFT from B
    StatementLoaded  => Column[
      Expanded(SingleChildScrollView[
        SectionCard hero(Row[
          Column(statementOwes label + MoneyText xxl danger),
          Column(openInvoiceCount TS.medium12 + lastPayment)      // count demoted, one line
        ] + hairline allocationRule hint when open>1),
        SectionHeader(openInvoicesHeader) + DividedList of _InvoiceLedgerRow,
        SectionHeader(paidOffHeader)      + DividedList(AppListTile + CustomBadge success + chevron),
        SectionHeader(paymentsHeader)     + DividedList(AppListTile),
      ]),
      FormFooter(recordPayment)                                   // sticky, hidden at zero
    ]
```

Kit to reuse (under `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets`):
`app_scaffold.dart`, `section_card.dart`, `section_header.dart`, `divided_list.dart`,
`app_list_tile.dart` (open row = AppListTile; trailing remaining `MoneyText` column, meta `%` track
Container — both slots exist), `custom_badge.dart`, `custom_icon_button.dart`, `form_footer.dart`
(→ `custom_elevated_button.dart`), `money_text.dart` (`MoneyText.inlineStyle` covers in-subtitle amounts
— no new MoneySize needed), `custom_error_view.dart`, `scrollable_center.dart`. Theme tokens from
`app/theme/*`.

New components: one feature-local `lib/features/debts/view/widgets/invoice_ledger_row.dart` (replaces
`deferred_invoice_card.dart`: ruled AppListTile, remaining dominant + thin % track). No new shared kit
widget, no new icon.

`--p-*` proposals: none (brand fixed; all colours resolve to existing `--c-*` tokens).

New ARB copy to confirm with owner: `statementSettled` «خالص الحساب» (zero-owed head); open-row meta
«دفع {paid} ج.م من {total} ج.م»; `paymentAllocation` reworded «{amount} ج.م على فاتورة {number}»
(money frame + «فاتورة», extends audit P2#6 to the multi-allocation case).
