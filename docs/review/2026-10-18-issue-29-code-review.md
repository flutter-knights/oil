# Code review — issue #29 (WhatsApp: the PDF into the chat)

**Date:** 2026-10-18
**Scope:** `640df07..HEAD` on `29-whatsapp-send-a-customer-their-balance-or-invoice-07-08` (34 commits,
`git diff main...HEAD`). This report covers the **2026-10-18 PDF-to-chat revision** (spec D11–D23): the native
`com.flutterknights.oil/whatsapp` send intent and `sendOnWhatsapp` with the share-sheet fallback; `buildStatementPdf`
and the `pdf_parts.dart` extraction; `StatementCubit`'s send state machine and `Statement.allInvoices`;
`FormFooter.primaryTone`; the vendored Font Awesome brands font, `AppIcons.whatsapp` and its licence; 07's send-choice
sheet, button and listener; 08's footer; the captions; the dropped `whatsappUri`/`AppIcons.message`/`AppIcons.print`;
and the docs. The 2026-10-17 wa.me round (now superseded) has its own `2026-10-17-issue-29-code-review.md` and
`2026-10-17-issue-29-simplify.md`.
**Method:** a whole-branch review on the most capable model, four angles — correctness, conventions, tests, and the gate
run — each with a sceptic challenging its findings. Reviewers read the spec (incl. the D11–D23 revision) and plan, the
full diff, every changed `lib` and test file, and the native/manifest/provider files. The gate reviewer ran all three
gates in the worktree: `dart format` clean (358 files, 0 changed), `flutter analyze` clean, `flutter test` green, and
opened every test to confirm it fails when the code is wrong rather than trusting its name. The native send
(`MainActivity.kt`, the `FileProvider`, `whatsapp_paths.xml`) is not unit-testable and is deferred to the user's phone
checks on `test`, as the spec and plan prescribe.
**Verdict:** ready to merge. No Critical or Important issue survived the sceptic. One finding entered as Important and
the sceptic downgraded it to minor; it and every confirmed minor are fixed in `fd30073`. The suite runs 1402/1402 (1396
before, +6 new cases).

## The confirmed finding — downgraded Important → minor, then fixed

**Statement PDF figures, ordering and the «خالصة» badge were pinned only structurally.** The property the plan's
Review Focus 1 names — the statement PDF's per-invoice paid/remaining sum to `statement.remaining`, via live
`getInvoice` — was pinned everywhere except at the PDF layer itself. `statement_pdf_test` asserted only the MediaBox
size, the presence of the green/red colours, the ` 14 Tf` size, page counts and `BT` counts; the rendered totals and
the payment order were never read. So three mutations passed the whole 1396-test suite: folding the wrong field into
`totalRemaining`, dropping `.reversed` on the payments, and dropping the «خالصة» badge. The plan's Step-2 `// totals`
test was listed but never implemented, and unlike the two drops the Task-6 deviation ledger discloses (the
«خالصة»-green test and the non-duplicated data-source test), this omission had no ledger entry; the spec's D17 claim
"A test pins the order" was inaccurate.

**Sceptic:** real, but **minor** — a coverage/regression-safety gap, not a live bug; the code is correct today.
The branch's established PDF-test bar (`invoice_pdf_test`, shipped #14) is itself entirely structural because embedded
PDF text is font glyph IDs, not readable digits; the substantive risk (live paid figures, invoice order) is pinned
upstream in `sales_local_data_source_test` and `statement_cubit_test`, and the customer-facing headline balance is
exact-tested in 07's caption. The reviewer's fix addresses future-regression safety, not a current defect.

**Fix (`fd30073`).** Taking the reviewer's own suggested route — make the folds a testable pure helper — rather than
decoding glyphs:

- `statementTotals(List<Invoice>)` returns `(invoices, paid, remaining)` as a record; `buildStatementPdf` folds through
  it. A unit test asserts the three sums over the two open invoices (1500 / 200 / 1300) and that `remaining` equals
  `sampleStatement().remaining` — so a swapped fold field, and the "equals 07's balance" property, both fail.
- `Statement.paymentsOldestFirst` (a getter beside `allInvoices`) owns the `payments.reversed`; `_payments` uses it and
  `statement_test` pins the reversal. Dropping `.reversed` now fails. Spec D17's builder-check line was corrected to
  name the getter, making "a test pins the order" true.
- A `statement_pdf_test` case renders a paid-off invoice against an owing one with the same line and asserts the
  drawing carries exactly one more text object **and** one more `green700` fill — pinning the badge and, incidentally,
  disproving the ledger's claim that the green is inseparable from the paid total row.

Each new test was seen to fail against its mutation before the code was restored.

## Whole-branch minors — all fixed in `fd30073`

| # | Finding (angle) | Fix |
|---|---|---|
| 1 | The statement PDF's closing totals were never asserted numerically; `invoice.total` summed into «إجمالي المتبقي», or Σpaid/Σremaining swapped, would pass (correctness / conventions) | The `statementTotals` helper + its unit test above; covers open mode (one total) and full mode (all three) |
| 2 | Full-mode payment order (`.reversed`) was unobservable — `sampleStatement`'s default is a single payment, so `.reversed` was a no-op in every test (conventions) | `Statement.paymentsOldestFirst` + a two-payment model test asserting oldest-first |
| 3 | The «خالصة» badge green could not be distinguished from the paid total row, per the ledger (correctness) | The paid-off-vs-owing render test pins both the extra text object and the extra `green700` |
| 4 | `primaryTone` test overclaimed: titled "fills the primary green with a white label and icon" but asserted only `button.tone == AppTone.success`, the pass-through (conventions) | It now reads the painted `Material` fill (`green700`), the label's `RenderParagraph` colour and the `IconTheme` colour (both white/`onSolid`); a new no-tone case asserts the fill falls back to the theme's `colorScheme.primary` |
| 5 | The busy guard was tested only on the `ready` branch, never on a second `send()` while `inProgress` (conventions) | A cubit case gates `getInvoice`, calls `send` again mid-flight, and asserts no second `getInvoice` (checking the gate count, not the state list, since the cubit skips an equal re-emit) |
| 6 | The share-fallback path never asserted `done()`, so a `done()` made conditional on a true channel reply would leave «واتساب» disabled forever after any fallback send, uncaught (tests) | The false-reply test now captures the cubit and asserts `doneCalls == 1`. The failed-send test is left alone: the listener never calls `done()` on `failed`, and `failed` is not `isSending`, so the button re-enables by design |
| 7 | Spec D17 "the statement PDF never prints the customer's phone" had no test (tests) | A `statement_pdf_test` case renders a phone-carrying customer and a phone-less one and asserts the drawings are identical, as the "no shop" test does |

## Residual (deferred minor)

- The `statementTotals` helper test pins the three sums, not **which** record field each closing `pdfTotalRow` draws:
  swapping `totals.invoices` and `totals.remaining` between two rows would still sum correctly and not fail. Catching
  that needs decoding the glyph-encoded figure on the page, which is not the project's PDF-test practice (every
  `invoice_pdf_test`/`statement_pdf_test` assertion is structural). The customer-facing figure stays exact-tested in
  07's caption, so the risk is a mislabelled PDF row only.

## Rejected

- None. The sceptic refuted no finding; the only movement was the Important → minor downgrade recorded above.

## Confirmed clean (sampled from the angle reports, not re-fixed)

- The Dart send path is fully exercised through the mocked `com.flutterknights.oil/whatsapp` channel: the temp PDF
  write under `<temp>/whatsapp/`, the `sendFile` call with path/text/phone, and false / `PlatformException` /
  `MissingPluginException` falling back to share_plus with the same file and caption; a throwing PDF or share shows
  `genericError` and makes no channel call. No test touches a real intent.
- `whatsappNumber` normalization and the null → no-jid path are pinned at helper and view level; both statement modes
  and zero-balance-sends-full are pinned; captions are compared with exact `equals`, isolate marks as escapes.
- `printing` is still a dependency and still used (`PdfPreview` + `Printing.sharePdf`); `wa.me` / `whatsappUri` /
  `AppIcons.message` / `AppIcons.print` / `invoicePrint` are gone with no residual references.
- The Font Awesome brands font and licence match the plan's pinned hashes, are declared in `pubspec`, registered, and
  loaded in `pump_app`; `invoice_pdf_test` is unchanged and confirms the `pdf_parts` extraction is byte-identical.

## Gate run (post-fix)

- `dart format --output=none --set-exit-if-changed lib test` → 358 files, 0 changed.
- `flutter analyze` → No issues found!
- `flutter test` → 1402/1402 passing.

## Still owed (not this review's work)

- The user's phone run on `test`, which the spec and plan defer there: the native send to WhatsApp and WhatsApp
  Business, the share-sheet fallback with neither installed, the chat picker with no usable phone, the Arabic file name
  and caption, and the PDF's RTL layout in a chat. No automated test reaches the native intent.
- The gaps the spec's own "Not built yet" keeps: no send from 06, no bulk or scheduled reminders, no image instead of
  a PDF, and 08 no longer prints (the shop has no printer).
