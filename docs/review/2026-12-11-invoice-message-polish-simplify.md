# Invoice message polish: simplify and rules review

Branch invoice-message-settings, diff origin/main...HEAD (3 commits, 12 files). Lens: simplify and house rules.
Verified: `flutter analyze` clean; `flutter test test/features/sales` all pass.

## Verdict
The code change is small and lean. No blocker. Four nits, none touching behaviour.

## Dropped settings card: no trace
- Net diff touches nothing under `lib/features/settings`, `lib/core`, `lib/app`, the database, backup, hydrated storage or DI.
- Grep of lib, test, docs, CLAUDE.md, .claude for the dropped names (message settings, balance toggles, `…Owed` keys): the only hits are the
  superseded #48 spec/plan (history) and the new spec/plan saying the keys are gone.
- ARB: `whatsappInvoiceOwed` and `whatsappDebtInvoiceOwed` removed from ar and en; `whatsappBalanceLine` added with a description and
  placeholder. `lib/l10n/gen` matches the ARBs (three generated files shrink by exactly those two keys).
- The three-commit history still has the settings card in `69a2c7d`/`eadcbf6`; the PR is squash-merged, so it will not reach main.

## House rules
- Comments: none added in lib, test or ARB `description`s beyond the ARB convention. Pass.
- Redundant type annotations: none (`_fileName(Invoice invoice)` is a parameter type). Pass.
- Hex outside app_colors: none. Schema, database, backup: untouched. Pass.
- l10n: the caption is two whole strings; the balance line is its own string, and only the `\n*…*` wrapper is composed in Dart. That is
  WhatsApp markup rather than prose, so it is not a concatenated sentence. Pass.

## Findings (all nit)
1. Stale reasoning in `docs/superpowers/specs/2026-12-10-invoice-account-total-design.md` D2: it says «والباقي عليك» already says what
   is owed and that two strings `…Owed` are added. Both are now false, and the file has no pointer to the superseding spec. CLAUDE.md
   links both specs, so a reader gets contradictory copy. Fix: one line at the top of the #48 spec, "Superseded in part by
   2026-12-11-invoice-message-polish-design.md (D1)". The #48 plan has the same exact old copy.
2. File-name separator differs from the statement's. Invoice: «فاتورة 1065 - 25-09-2026.pdf»; statement
   (`statement_view.dart:303`): «{title} {dd-MM-yyyy}.pdf» with a space only. Both use `AppFormat.fileDate`, so nothing is duplicated,
   but the two documents sent from the same app name the date differently. The spec fixes " - " as the owner's wording, so this is
   deliberate; just confirm it.
3. `app_en.arb` `whatsappDebtInvoice` was reworded to "and {remaining} EGP remains" although WhatsApp copy is always Arabic and the
   English strings are never rendered. Harmless, kept in parity with Arabic; not required.
4. `sale_text.dart`: the `isDebt ? ar.whatsappDebtInvoice(...) : ar.whatsappInvoice(...)` split across seven lines to inline
   `AppFormat.money(remaining)`. Keeping a local `left` (as before) would read a little flatter. Taste only.

## Tests
- `sale_text_test.dart`: the old four caption tests became a `the balance line` group of three plus the standalone "one debt is this
  invoice gets no line" test. No redundancy: cash, آجل and paid-off آجل are distinct branches of `isDebt` x `owesOnOthers`.
  The old "(false,false)" cash caption stays covered by the head tests.
- `invoice_view_test.dart`: shares `_pdfName`, so the date in the file name is asserted for both «مشاركة» and the WhatsApp send and the
  share-sheet fallback. No view test covers the balance line, and none needs to: `whatsappMessage` is pinned in `sale_text_test.dart`.

## CLAUDE.md accuracy
- The caption paragraph matches the code (bold line, cash or آجل, no setting, `Invoice.owed`, file name, both specs linked).
- The real-users note replaces "schema stays at version 1 until the first release" and keeps the two later "clears its app data once"
  lines (382, 481) with a pointer that they describe how earlier columns were added. Accurate and consistent with the memory note.
- "No screen or PDF changed" was dropped; correct, since the PDF's file name changed.
