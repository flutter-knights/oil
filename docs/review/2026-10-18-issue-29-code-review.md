# Code review — issue #29 (WhatsApp: the PDF into the chat)

**Date:** 2026-10-18
**Scope:** `640df07..fd30073` on `29-whatsapp-send-a-customer-their-balance-or-invoice-07-08` — the 34-commit branch
(`git diff main...HEAD`) and this review's fixes; this report is the only change after. It covers the **2026-10-18
PDF-to-chat revision** (spec D11–D23): the native `com.flutterknights.oil/whatsapp` send intent and `sendOnWhatsapp`
with the share-sheet fallback; `buildStatementPdf` and the `pdf_parts.dart` extraction; `StatementCubit`'s send state
machine and `Statement.allInvoices`; `FormFooter.primaryTone`; the vendored Font Awesome brands font,
`AppIcons.whatsapp` and its licence; 07's send-choice sheet, button and listener; 08's footer; the captions; the dropped
`whatsappUri`/`AppIcons.message`/`AppIcons.print`; and the docs. The superseded 2026-10-17 wa.me round has its own
`2026-10-17-issue-29-code-review.md` and `2026-10-17-issue-29-simplify.md`.
**Method:** a whole-branch review on three angles — correctness, conventions, and tests — reading the spec (incl. the
D11–D23 revision) and plan, the full diff, and every changed `lib`, test, native and manifest file. The tests angle ran
all three gates in the worktree and opened every test to confirm it fails when the code is wrong rather than trusting
its name: `dart format --output=none --set-exit-if-changed lib test` clean (358 files, 0 changed), `flutter analyze`
clean, `flutter test` green. A sceptic challenged the one finding that entered as Important; the minors were not
challenged. The native send (`MainActivity.kt`, the `FileProvider`, `whatsapp_paths.xml`) is not unit-testable and is
deferred to the user's phone checks on `test`, as the spec and plan prescribe. After the fixes, the gates are clean
again and the suite runs 1402/1402 (1396 before, +6 new cases).
**Verdict:** ready to merge. No Critical or Important issue survived. The one Important finding was downgraded to minor
by the sceptic; it and every confirmed minor are fixed in `fd30073`.

## The confirmed finding — Important, downgraded to minor, then fixed

**The statement PDF's figures, payment order and «خالصة» badge were pinned only structurally.** The property the
plan's Review Focus 1 names — the statement PDF's per-invoice paid/remaining sum to `statement.remaining`, via live
`getInvoice` — was pinned everywhere except at the PDF layer itself. `statement_pdf_test` asserted only the MediaBox
size, the presence of the green/red colours, the ` 14 Tf` size, page counts and `BT` counts; the rendered totals and
the payment order were never read. So three mutations passed the whole 1396-test suite: folding the wrong field into
`totalRemaining`, dropping `.reversed` on the payments, and dropping the «خالصة» badge. The plan's Step-2 `// totals`
test was listed but never implemented and left no deviation-ledger entry, unlike the two drops the Task-6 ledger does
disclose; and spec D17's "A test pins the order" was inaccurate.

**Sceptic — downgraded to minor:** real, but a coverage/regression-safety gap, not a live bug; the code is correct
today. The branch's established PDF-test bar (`invoice_pdf_test`, shipped #14) is itself entirely structural because
embedded PDF text is font glyph IDs, not readable digits; the substantive risk (live paid figures, invoice order) is
pinned upstream in `sales_local_data_source_test` and `statement_cubit_test`, and the customer-facing headline balance
is exact-tested in 07's caption.

## Whole-branch review — fixed in `fd30073`

| # | Finding (angle) | Fix |
|---|---|---|
| 1 | The closing totals were never asserted numerically; summing `invoice.total` into «إجمالي المتبقي», or swapping Σpaid/Σremaining, would pass (correctness) | A pure `statementTotals(List<Invoice>)` record helper that `buildStatementPdf` folds through, with a unit test over the two open invoices (1500 / 200 / 1300) that also asserts `remaining` equals `sampleStatement().remaining` (07's balance) |
| 2 | Full-mode payment order (`.reversed`) was unobservable — `sampleStatement`'s default is one payment, so `.reversed` was a no-op in every test (conventions) | `Statement.paymentsOldestFirst` (a getter beside `allInvoices`) owns the reversal; `_payments` uses it; a two-payment `statement_test` pins oldest-first; spec D17 was corrected to name the getter |
| 3 | The «خالصة» badge could not be distinguished from the paid total row, per the ledger (correctness) | A `statement_pdf_test` case renders a paid-off invoice against an owing one with the same line and asserts exactly one more text object **and** one more `green700` fill — pinning the badge and disproving the ledger's "green is inseparable" claim |
| 4 | `primaryTone` test overclaimed: titled "fills the primary green with a white label and icon" but asserted only `button.tone`, the pass-through (conventions) | It now reads the painted `Material` fill (`green700`), the label's `RenderParagraph` colour and the `IconTheme` colour (both `onSolid`); a new no-tone case asserts the fill falls back to `colorScheme.primary` |
| 5 | The busy guard was tested only on `ready`, never on a second `send()` while `inProgress` (conventions) | A cubit case gates `getInvoice`, calls `send` again mid-flight, and asserts no second `getInvoice` |
| 6 | The share-fallback path never asserted `done()`; a `done()` made conditional on a true channel reply would leave «واتساب» disabled forever after any fallback send, uncaught (tests) | The false-reply test captures the cubit and asserts `doneCalls == 1` |
| 7 | Spec D17 "the statement PDF never prints the customer's phone" had no test (tests) | A `statement_pdf_test` case renders a phone-carrying and a phone-less customer and asserts the drawings are identical, as the "no shop" test does |

Each new or strengthened test was seen to fail against the matching mutation before the code was restored.

## Rejected

- None. The sceptic refuted no finding; the only movement was the Important → minor downgrade above.

## Rulings taken during the run

- **A pure helper, not glyph decoding.** PDF figures are embedded-font glyph IDs, so numbers cannot be read from the
  bytes. The folds and the reversal were extracted to `statementTotals` and `paymentsOldestFirst` and tested directly,
  the reviewer's own suggested route.
- **The payments getter lives on the model**, beside `allInvoices`, not inline in the PDF builder — symmetric and
  reused as `allInvoices` is.
- **`done()` is deliberately not asserted on `failed`.** The listener never calls it there, and `failed` is not
  `isSending`, so the button re-enables by design; only the fallback (`false` reply) path gained the `doneCalls` check.
- **The `inProgress` guard asserts the `getInvoice` gate count, not the state list**, because the Cubit skips an emit
  equal to the current state, so a missing guard would re-emit the same `inProgress` and leave `states` deceptively
  untouched.

## Deferred (minor)

- The `statementTotals` test pins the three sums, not **which** field each closing `pdfTotalRow` draws: swapping
  `totals.invoices` and `totals.remaining` between two rows would still sum correctly and not fail. Catching that needs
  decoding the glyph-encoded figure on the page, which is not the project's PDF-test practice. The customer-facing
  figure stays exact-tested in 07's caption, so the risk is a mislabelled PDF row only.
- The user's phone run on `test`, which the spec and plan defer there, is still owed: the native send to WhatsApp and
  WhatsApp Business, the share-sheet fallback with neither installed, the chat picker with no usable phone, the Arabic
  file name and caption, and the PDF's RTL layout in a chat. No automated test reaches the native intent.
- The spec's own "Not built yet" stands: no send from 06, no bulk or scheduled reminders, no image instead of a PDF,
  and 08 no longer prints (the shop has no printer).
