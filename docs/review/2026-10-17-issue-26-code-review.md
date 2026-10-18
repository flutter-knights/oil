# Code review — issue #26 (used oil)

**Date:** 2026-10-17
**Scope:** `640df07..9c0b57e` on `26-used-oil-one-product-no-stock-the-whole-price-is-profit-05-04-03`, the spec, the plan
and eight build commits: the `used_oil` column and `Product.usedOil`; the strings; running low and 04's stock line;
selling with no stock (`_takeStock`, `shortageFor`, 03b's «متاح» helper); the «المخزون» file's filter and the profit
chain; `NewProductCubit`'s used-oil branch and 05's switch; CLAUDE.md, widgets.md and theming.md. The fixes below are
`d7cfe9f..12f6415`, then this report.
**Method:** a whole-branch review from three angles, each read against the spec's D1–D10 and Testing table and the full
`git diff main...HEAD`: correctness (every stock reader grepped and checked against D6, the profit chain, the schema and
backup, 05), conventions (the rule files, the kit, theming, strings, architecture, the global rules, the docs and the
commit trailers) and tests (each new guard asked whether its test fails without it). A sceptic challenged the one
finding rated above minor; it held, downgraded to minor. No finding was refuted.
**Verdict:** ready to merge. No Critical or Important issue; every finding was fixed.

## Whole-branch review — fixed in `d7cfe9f`, `b0c52ce`, `68b9c1f` and `12f6415`

| # | Finding (angle, verdict) | Fix |
|---|---|---|
| 1 | The plan's Deviations note quoted the same title twice with literal U+2068/U+2069, so it showed the characters it says the tests avoid, and broke the second quote across a line (conventions, confirmed by the sceptic, important → minor; the tests angle filed the same defect as a minor) | `d7cfe9f`: the second quote is the escaped source `'\u2068زيت مستعمل\u2069 — 20 لتر'`, on one line |
| 2 | `SearchText.fold` drops dashes, tatweel and spaces, so a typed brand «-» and grade «ـ» at 20 L folded to a stopped used oil's empty key and offered it in 05's banner, against D7's "no typed identity can reach it" (correctness, minor) | `b0c52ce`: `start()` leaves used oil out of `_stopped`; a test failed first with the used oil as the match. Spec D7, the 05 section, the builder check and the Testing row now say so |
| 3 | Nothing refused a used oil of size 0 on the used-oil branch; the existing test covers only the ordinary one (tests, minor) | `b0c52ce`: a test in the used-oil group, proved against the branch without `positive: true` |
| 4 | 05's name field in used-oil mode was not pinned: required mark, no «اختياري», no automatic-name hint (tests, minor) | `68b9c1f`: the used-oil view test sees «اختياري» and the hint before the switch and neither after, with three `*` marks; each assertion proved against the view with its branch removed |
| 5 | On 04 the used-oil row's price, the Wrap's only child under `spaceBetween`, sat at the start edge, out of column with every other row's price (conventions, minor) | `12f6415`: the used-oil row aligns its Wrap to the end; the tile test compares the price's left edge with the Wrap's in Arabic and failed first (734 against 456). Spec D5's Meta line records it |

## Refuted

None.

## Rulings taken during the run

- D7 was overturned: it kept used oil in `_stopped` on the premise that no typed identity could reach it and that the
  branch leaving it out would be untestable. Finding 2 reached it, so the branch and its test went in.
- Finding 5 was fixed rather than added to the design owner's list: it is one ternary, and D5 only says the meta line is
  the price alone; the alignment matches the other rows.
- The plan's Task 6 text still says `_stopped` is unchanged: the plan records what was planned, and the spec carries
  the decision.

## Deferred (minor)

- Left by the reviewers as predating the branch or decided by the spec: the switch stays enabled during a save; a list
  price of 0 saves, and «رجّع السعر» puts 0 back (D3); a tiny size rounds to 0 ml in `millilitres()`; a negative
  «وفّرت» on 03 (flag 5); older Drive copies are refused and older installs clear their data once (D1, D9).
- Still with the design owner (spec flags 1–7): the switch and its place, the three-field form, 04's row, «جركن» for a
  barrel, one used oil held by the UI alone, used oil sorting first.
- Not run here: the device run in the spec's Testing section, with the phone's app data cleared once.

## Checks

| Check | At `9c0b57e` (reviewers) | After the fixes (`12f6415`) |
|---|---|---|
| `dart format --set-exit-if-changed lib test` | 349 files, 0 changed | 349 files, 0 changed |
| `flutter analyze` | No issues found | No issues found |
| `flutter test` | 1349 passed, 0 failed (1322 on main + 27) | 1351 passed, 0 failed (+2: the stopped match, the zero size) |
