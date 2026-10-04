# Code review — issue #7 (release readiness)

**Date:** 2026-10-04
**Scope:** `git diff b0e8513..a15183f` on `7-release-readiness-ci-android-identity-and-signing-platform-trim`
(7 commits; the 105 deleted platform files read as deletions only).
**Method:** five finders (Android build, CI, scope and removals, docs accuracy, merging with #6), each
finding then given to a sceptic who tried to refute it against the worktree, scratch builds and #6's
branch. 9 findings: 1 confirmed and fixed, 8 refuted.

## Fixed

| # | Where | Defect | Fix |
|---|---|---|---|
| 1 | `README.md` | The `keytool` command makes a PKCS12 keystore with one password, but the `key.properties` template asked for a separate `<key password>`. Following it word for word failed the release build with `Get Key failed: Given final block not properly padded` | The template uses `<keystore password>` for both lines and says so. Reproduced with a keystore made the README's way: a different `keyPassword` fails `:app:packageRelease`; the same password signs (`CN=Readme Key`) |

Graded minor by the reviewer; re-graded important, because the signing section is a deliverable and
following it literally fails.

## Refuted

| Finding | Why it stands |
|---|---|
| Release silently signs with the debug key when `key.properties` is absent | Spec D4 chose it so `flutter run --release` and CI work without the key; the README says so first |
| A `key.properties` missing `storeFile`, or empty, breaks every build | Loud, names `build.gradle.kts` line 37, and only hits whoever hand-wrote a file that departs from the four-key template |
| A relative `storeFile` resolves against `android/app/` | Gradle's `file()`; the error prints the full resolved path, and the README uses an absolute one |
| CI's concurrency group cancels an older run on `main` | Spec D5 chose it to save metered minutes; a cancelled run re-runs with one click |
| #6's plan runs `flutter build web` as its last check | It runs on #6's own branch, where `web/` still exists; the spec defers the requirement it comes from |
| The README says `*.jks` is git-ignored, but only under `android/` | Following the README keeps the keystore outside the repo and `key.properties` under `android/` |
| No one is set to fix `CLAUDE.md` after both merge | The spec's "After #6 merges" list names each line and says the second merge carries it |
| "No database exists before #6" holds only if #7 merges first | True on `main`; an uninstall loses only test data typed into a dev build |

## Verified by the executor before review

`flutter analyze` clean; 364 tests pass; debug and release APKs build; `aapt2` shows
`com.flutterknights.oil`, «الجنزوري», `com.flutterknights.oil.MainActivity`; `apksigner` shows the
debug certificate without `key.properties`, a throwaway one with it, and a missing keystore fails
`validateSigningRelease`; the app launches on an emulator and App info shows «الجنزوري»;
`git merge-tree` with #6's branch is clean.
