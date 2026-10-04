# Simplify — issue #7 (release readiness)

**Date:** 2026-10-04
**Scope:** `git diff origin/main...b2ee984` on `7-release-readiness-ci-android-identity-and-signing-platform-trim`,
platform-folder deletions excluded.
**Method:** four reviewers in parallel (reuse, simplification, efficiency, altitude). 8 findings, 6
applied after deduplication, 2 skipped.

## Applied

| # | Where | Finding | Change |
|---|---|---|---|
| 1 | `ci.yml` | `channel: stable` is `subosito/flutter-action`'s default | Removed |
| 2 | `ci.yml` | The debug build compiled three ABIs; CI only needs Gradle to run end to end | `--target-platform android-arm64`: about 220 MB less engine download and cache, 15–35 s less per warm run |
| 3 | `ci.yml` | No job timeout, so a hung run could bill GitHub's 360-minute default | `timeout-minutes: 20`, about twice the measured 9.5-minute cold run |
| 4 | `README.md` | CI was described twice, the two disagreed on triggers, and the versions appeared twice | One CI sentence under Check; the versions stay once, under Prerequisites |
| 5 | `build.gradle.kts` | `key.properties`' existence was checked twice, with a top-level `Properties` nothing read when the file was absent | One check inside `signingConfigs`; the file is read only when it exists |
| 6 | plan, Task 5 | The plan's README copy still had the two-password template the code review fixed | Matches the shipped README |

The spec's D5 now names the arm64 build and the timeout.

## Skipped

| Finding | Why |
|---|---|
| Keep the Flutter version only in `pubspec.yaml` (`environment.flutter`) and point CI at it with `flutter-version-file` | `pubspec.yaml` belongs to #6, and an exact SDK pin there would block every other local Flutter version |
| Set the spec's status to implemented | The earlier specs keep "Draft for review" after merge; this one follows them |

## Verified after the changes

`flutter analyze` clean; 364 tests pass. Release signing re-checked on the new
`build.gradle.kts`: the debug key without `key.properties`, a throwaway key with it, and a missing
keystore fails `validateSigningRelease`. `flutter build apk --debug --target-platform android-arm64`
builds an APK carrying only `lib/arm64-v8a/libflutter.so`.
