# Code review — issue #24 (Google Drive backup)

**Date:** 2026-10-10
**Scope:** `e4880db..229f080` (plus this report and a spec touch-up) on `24-google-drive-backup-back-up-restore-and-the-last-backup-pill`: `google_sign_in`,
`googleapis`, `connectivity_plus` and `http`; Android Auto Backup off; `AppFormat.fileStamp`; the backup strings; three
new failures and `fromException`'s new branches; `lib/features/backup/` (the copy model, `VACUUM INTO` snapshots and
restore in place, the Drive data source over a timed bearer client, the repository, the app-scoped hydrated
`BackupCubit`, three sheets and 09's card); `OilApp`'s provider and lifecycle listener; `SettingsView.extraCards`;
home's `BackupStatusChip`; the docs and the README's Google Cloud setup.
**Method:** before execution, the plan's 13 tasks were replayed in order in one clean worktree (every edit matched, 1298
tests green twice). Tasks 1–3 (small, independent, fully specified) went to one implementer and one reviewer; Tasks
4–13 each had a fresh implementer and a fresh reviewer, the SQLite restore, the Drive data source, the Cubit and the
card on the most capable model. Then came a whole-branch review: four reviewers on the most capable model, one per
angle (correctness and data safety, UI/RTL/kit/accessibility, tests, spec and conventions), with a sceptic challenging
each one's findings. `dart format` is clean, `flutter analyze` is clean, `flutter test` passes 1322/1322, and
the debug arm64 APK builds with google_sign_in, connectivity_plus and the new manifest rules (134.1 MB).
**Verdict:** ready to merge. One task review found an Important gap (fixed in its round); the whole-branch review found
no Critical or Important issue, and its confirmed minors were fixed.

## Per-task reviews

| Task | Finding | Fix |
|---|---|---|
| 5 (the Drive data source) | `requestTimeout` covered only the wait for the response headers: googleapis reads list, error, session and chunk bodies with no limit, so a connection stalling after the headers would hold the card busy (plan-mandated) | `_BearerClient` times out the body stream too; a stall-after-headers test; the 401 clear-then-reauthorize order, a 401 on an upload's last chunk (the file re-read in full) and a long download pinned |
| 10 (the card) | A dismissed confirmation or copies list was not pinned to cancel (implementer's own flag) | Two tests, each failing against a card that restores on a dismissal |

## Whole-branch review — fixed in `9d92b95`, `dba917b` and `229f080`

| # | Finding (angle or task review) | Fix |
|---|---|---|
| 1 | A fresh database's first open counted as a change, so a brand-new phone's restore confirmation warned of unsaved changes it did not have (correctness) | `watchChanges()` starts after the database is open; a test opens a new database and sees no change until a real write |
| 2 | 09's two buttons cut a word in half at 320 dp ×1.5 and 360 dp ×2 («استر/جاع», «دلوق/تي», «Rest/ore») (UI) | The card measures each label's widest word and stacks the buttons full width before a word would break |
| 3 | A copy with an empty settings table passed every check, leaving `SettingsCubit` without its row (task review) | Restore refuses a copy without exactly one settings row |
| 4 | Untested: the busy guard on automatic runs, a tapped upload prompting, a second offline episode, the card's `listenWhen`, health left as it was by a tapped failure, a write during a silent upload that started pending, the snackbars' tone (tests, task reviews) | Each pinned by a test proved against the mutation that removes its code |
| 5 | The `/new-view-model` skill still called `BackupCubit` "later"; architecture.md's import chain omitted home → backup (conventions, task review) | Both updated |

## Rejected

- «The backup card disappears while settings load or fail»: as planned since 09's first card slot; the copy that would
  leave settings empty is now refused (#3).
- «English reads "Last backup: Today 2:14 PM" with a capital T»: main's convention for `relativeDay` inside a phrase
  («Last payment: Today»).

## Rulings taken during the run

- Authorization only: `google_sign_in`'s authorization client asks for `drive.appdata`; no sign-in, no Web client, no
  `--dart-define` (spec D2). The `extension_google_sign_in_as_googleapis_auth` package was dropped for a private bearer
  client that closes its connection and times out.
- Restore keeps the database open: `ATTACH`, validate, one transaction, `markTablesUpdated`; every tab redraws with no
  restart (D5). Only the `UPDATE … max(seq, …)` sequence statement runs; the copy loop already creates each table's row.
- Retries run whenever the Cubit is not busy, not only when idle: a tapped `NetworkFailure` leaves `failed`.
- The home pill's label sits in a `Flexible`, so an older backup in English at 320 dp ×2 wraps instead of overflowing.
- Tasks 1–3 went to one implementer and one reviewer as a batch.
- Commits name the model that wrote them in their `Co-Authored-By` line.

## Deferred (minor)

- The first-backup question's «نسخ الموبايل ده» cuts «الموبايل» at 320 dp ×2 in Arabic: the kit's `FormFooter` splits
  its two buttons evenly without measuring, so fixing it changes every sheet.
- If the first `SELECT 1` behind `watchChanges()` failed, the stream would end and later writes would not mark `pending`
  for that session; only a database that cannot open gets there, and then every screen fails too. A write between
  `start()` and that query's reply is not counted (startup only).
- The card stacks its buttons 2–4 dp before strictly needed at large text (Material narrows the icon gap); the safe
  direction.
- `_initialized ??= signIn.initialize()` keeps a failed future: if Play services fails to initialise once, Drive calls
  fail until the app restarts.
- A `discard` that threw inside a `finally` would mask the outcome (it only deletes an existing file); a failed prune is
  ignored silently by design; no test reaches a throw inside the restore transaction (probes only); the
  `!context.mounted` guard and the real found → restoreInstead → choosing handoff are untested; the sheets' pop tests
  run in Arabic only; the pill's icon size is a literal 16; a `lastBackupAt` after today is untested.
- Still with the design owner (spec Risks): authorization without a visible account, no sign-out or switch; the status
  lines, the snackbars, the three sheets and the pending warning; the solid `blue700` pill (the frame's translucent
  white is about 3.5:1), hidden with no backup and not tappable; no scheduled backup; a restore making the next copy;
  one phone per account.
- Not run here: the Google Cloud setup (README) and the phone check — back up in both languages, a sale then background,
  airplane mode then reconnect, restore an older copy with 02 and 06 open, a second install reaching the first-backup
  question, a dismissed picker (status 16 expected), a reinstall starting empty, and an upload interrupted by
  backgrounding.
