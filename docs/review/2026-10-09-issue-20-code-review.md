# Code review — issue #20 (settings)

**Date:** 2026-10-09
**Scope:** `c85292a..8583da6` on `20-settings-shop-data-currency-and-the-default-threshold-09`: the one-row
`settings` table and its seed, the settings data layer, the settings strings, the app-scoped `SettingsCubit` (in
`OilApp`) and `ShopCubit`, the settings tab (09) and the shop sheet, new product (05) seeding the default threshold,
the invoice header (the stored name, the phone and the address), home's hero name, and the docs.
**Method:** before execution, the plan's 9 tasks were replayed in order in one clean worktree (every edit matched, 1033
tests green). Tasks 1–3 (table, data, strings) went to one implementer and one reviewer; Tasks 4–9 each had a fresh
implementer and a fresh reviewer, the Cubits, the screen and the invoice on the most capable model, the invoice
reviewer re-rendering six header samples. Then came a whole-branch review: four reviewers on the most capable model,
one per angle (correctness and data, UI/RTL/kit/accessibility, tests, spec and conventions), with a sceptic challenging
each one's findings. `dart format` is clean, `flutter analyze` is clean, `flutter test` passes 1042/1042, and the
debug arm64 APK builds (127.0 MB).
**Verdict:** ready to merge. Every task passed its first review; the whole-branch review found no Critical or
Important issue, and its confirmed minors were fixed.

## Whole-branch review — fixed in `8583da6`

| # | Finding (angle or task review) | Fix |
|---|---|---|
| 1 | The settings seed was a plain insert: a first launch killed between the insert and drift's `user_version` write re-ran `onCreate` next time, the insert failed on the unique id, and every query in the app failed until the data was cleared (correctness) | The seed inserts or ignores; a test reopens a database whose version was reset and still reads one row and the other tables |
| 2 | «العملة» and its value, and the threshold's title and hint, were separate TalkBack stops (UI) | Each is one `MergeSemantics` stop |
| 3 | A shop name long enough to wrap printed its lines right-aligned under a centred block, Arabic and Latin alike (UI) | The header name is centred line by line |
| 4 | Tests that could not fail: `ShopCubit`'s unchanged-text guard, an empty bound assertion; untested paths: a second error snackbar, the sheet's dismissal, "neither" leaving no trace on the invoice, the caret after the seed, the error fallback on home (tests, task reviews) | Each pinned by a test that fails without its code |
| 5 | The `/new-view-model` skill still named only `LocaleCubit` as app-scoped (conventions) | It names `SettingsCubit` and how a stream-watching one is started and closed |

## Rulings taken during the run

- One typed `settings` row (name, phone, address, default threshold) instead of frame 10's key/value rows; the
  language stays in `LocaleCubit`, and the currency is not stored (the app is EGP only).
- The schema stays at version 1 (no migration before the first release): **a phone that ran an earlier build clears
  the app's data once.**
- `SettingsCubit` is app-scoped beside `LocaleCubit`; views of home, the invoice and 09 read it from context — the one
  documented exception to "never another feature's ViewModels".
- `app_router_test`'s `pumpRouter` provides `SettingsCubit` from Task 4, because the gallery test taps the settings
  tab once 09 reads it.
- The invoice's contact line: only the address is `Flexible`, the row is top-aligned, and a bare «·» is padded 4 —
  each from what the render showed.
- Tasks 1–3 went to one implementer and one reviewer as a batch.
- Commits name the model that wrote them in their `Co-Authored-By` line.

## Deferred (minor)

- At 2× text the shop row's phone breaks mid-number: «على الفاتورة» as the row's trailing badge leaves the subtitle
  about 95 px. A design question (the badge's place under large text).
- A contact line costs one item on the invoice's first page (five one-line آجل items, seven cash).
- A long address with no phone wraps start-aligned under the centred name.
- Home's hero shows `appTitle` for the instant before settings load, then the stored name (every English launch).
- Still with the design owner: the undrawn shop editor (a sheet), the currency row without a chevron, the stored name
  in an English UI, one typed row instead of key/value, 09's card rhythm, and the backup and Excel cards left out until
  their phases.
- Not run here: the on-device check in both languages after clearing the app's data once — edit the shop (clear the
  phone, then the address), step the threshold to 0 and 5 and open a new product, print an invoice, and check home's
  hero.
