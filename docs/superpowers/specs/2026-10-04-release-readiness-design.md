# Release Readiness — Design

**Date:** 2026-10-04
**Status:** Draft for review
**Issue:** #7 · branch `7-release-readiness-ci-android-identity-and-signing-platform-trim` · PR → `main`
**Runs beside:** #6 (`6-data-layer-local-database-models-and-repositories`), in its own worktree. Neither
branch depends on the other.

## Intent

Finish the bootstrap work issue #1 listed and never did, and make oil an Android-only app with its
own identity, a release key and CI. The branch must merge with #6 without a conflict, so it changes
no file #6 changes.

**Success:**

- CI is green on the PR, and runs on every later PR and push to `main`.
- The app installs as `com.flutterknights.oil` and shows «الجنزوري» under its icon.
- `flutter build apk --release` signs with the key named in `android/key.properties` when the file
  exists, and with the debug key when it does not.
- `git merge-tree` of this branch and #6's reports no conflict.

## Scope

**In:** deleting the iOS, web and desktop targets; the Android application ID, package and label; the
release signing config; the CI workflow; the README.

**Out:**

- `CLAUDE.md`, any Dart file, `pubspec.yaml` and `pubspec.lock` — #6 edits all four (see "After #6
  merges").
- A launcher icon: no artwork exists yet.
- Store listing, versioning policy, flavours, obfuscation, R8 rules: nothing needs them before the
  first release.

## Decisions

### D1 — Android only

The user chose Android only. `ios/`, `web/`, `linux/`, `macos/` and `windows/` are deleted (105
tracked files), and their five entries leave `.metadata`'s `migration.platforms`, with the
`ios/Runner.xcodeproj/project.pbxproj` line under `unmanaged_files`. The root `.gitignore` keeps its
template lines; they match nothing and cost nothing.

### D2 — `com.flutterknights.oil`

The org issue #1 named (`flutter create --org com.flutterknights`). `namespace` and `applicationId`
in `android/app/build.gradle.kts` change, and `MainActivity.kt` moves from
`kotlin/com/example/oil/` to `kotlin/com/flutterknights/oil/` with its `package` line. The manifest
refers to `.MainActivity`, so it needs no change for the move.

A new application ID is a new app to Android: the `com.example.oil` build already on a phone stays
installed beside it and must be uninstalled by hand. It holds only the language choice; no database
exists before #6.

### D3 — Launcher label «الجنزوري»

`android:label="الجنزوري"` in the main manifest. The full name, «محل الجنزوري للزيوت», is cut off under
an icon. One Arabic label for every phone language: the app itself ignores the device locale.

### D4 — Release signing from `key.properties`

`android/app/build.gradle.kts` loads `android/key.properties` (already in `android/.gitignore`, with
`*.jks` and `*.keystore`) when it exists. If it does, a `release` signing config is created from its
four keys (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`) and the release build type uses
it. If it does not, the release build type falls back to the debug config, so `flutter run --release`
and CI's builds still work on a machine without the key. The `flutter create` TODO comments about
the application ID and signing go, since this work answers them; the rest of the template file stays
as it is.

The keystore and `key.properties` never enter the repo. The README says how to make them and to back
the keystore up: updates to a published app must be signed with the same key.

### D5 — CI on GitHub Actions

`.github/workflows/ci.yml`, one job on `ubuntu-latest`, triggered by pushes to `main` and by every
pull request. A newer run on the same ref cancels the older one, and a run stops after 20 minutes.

Steps: checkout; Java 17 (Temurin, Gradle cache) — AGP 9.0.1 needs it; Flutter 3.44.6 stable, pinned
to match `.metadata` and cached; `flutter pub get`; `flutter analyze`; `flutter test`;
`flutter build apk --debug --target-platform android-arm64`. The build runs Gradle end to end, which
is where #6's native SQLite step would fail if it broke; one ABI proves that. The repo is private and
Actions is enabled.

### D6 — README

Replaces the one-line `# oil` with: what the app is (one sentence), prerequisites (Flutter 3.44.6, JDK
17, an Android SDK), setup (`flutter pub get`), run, analyze and test, the release key (the `keytool`
command, the `key.properties` format, where each file lives, and that neither is committed), and what
CI checks. Commands only; the architecture stays in `CLAUDE.md`.

## After #6 merges

Whichever of #6 and #7 merges second carries these, so neither branch touches the other's files:

- **`CLAUDE.md`:** CI exists (drop "There is no CI workflow yet"); drop `flutter build web` from the
  commands; the app is Android-only; issue #1's paragraph is done.
- **Web leftovers:** the `kIsWeb` branch in `lib/app/config/hydrated_cubit_config.dart`, the
  `flutter_web_plugins` dependency, and `test/main_compiles_test.dart`, which exists only to call
  `usePathUrlStrategy`.
- **#6's spec:** its Risks lines about iOS and web, and "`flutter build web` must still compile".

## Verification

| Check | Expect |
|---|---|
| `flutter analyze`, `flutter test` | clean; 364 tests, as on `main` |
| `flutter build apk --debug` | builds |
| `flutter build apk --release`, no `key.properties` | builds; `apksigner verify --print-certs` shows the debug certificate |
| same, with a throwaway keystore and `key.properties` | `apksigner verify --print-certs` shows the throwaway certificate |
| same, with `key.properties` naming a missing keystore | the build fails; no debug-signed fallback |
| `aapt2 dump badging` (or `apkanalyzer`) on the APK | package `com.flutterknights.oil`, label «الجنزوري» |
| run on an Android phone | launches; «الجنزوري» under the icon |
| CI on the PR | green |
| `git merge-tree --write-tree` with #6's branch tip | no conflict |

The throwaway keystore lives in the scratchpad and is deleted after the check.

## Risks

- **First CI run is slow:** Gradle and the Flutter SDK download once; both are cached after.
- **The NDK version Flutter asks for may be missing on the runner.** Gradle downloads it; if that fails,
  the first CI run says so and the step is fixed there.
- **Private-repo Actions minutes are metered.** One job per push; the cancel rule stops stale runs.
