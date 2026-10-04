# Release Readiness Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make oil an Android-only app with its own application ID, launcher label, release signing,
CI and README, without touching any file #6 changes.

**Architecture:** Platform folders go; the Android module gets its identity and a `key.properties`
signing config with a debug fallback; one GitHub Actions job checks every PR. No Dart changes.

**Tech Stack:** Flutter 3.44.6, AGP 9.0.1, Gradle 9.1.0 (Kotlin DSL), GitHub Actions.

**Spec:** `docs/superpowers/specs/2026-10-04-release-readiness-design.md`

## Global Constraints

- Work in the worktree `/Users/sameh/Documents/flutter_projects/oil-7`, branch
  `7-release-readiness-ci-android-identity-and-signing-platform-trim`. Never touch the main checkout.
- Do not change `CLAUDE.md`, anything under `lib/` or `test/`, `pubspec.yaml` or `pubspec.lock`.
- Write no comments. Remove only the two `flutter create` TODO comments this work answers; leave the
  other template comments.
- Application ID and namespace: `com.flutterknights.oil`. Launcher label: `الجنزوري`.
- CI: Flutter `3.44.6` stable, Java `17` Temurin, `ubuntu-latest`.
- Commit messages: an imperative sentence title, a short body, then
  `Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>`.
- Never merge the PR; the user decides. Merges are squash merges.

Tool paths used below:

```bash
BT=~/Library/Android/sdk/build-tools/37.0.0
SCRATCH=/private/tmp/claude-501/-Users-sameh-Documents-flutter-projects-oil/e3e45337-8d39-4d47-bd12-4c2d97cef706/scratchpad
```

## Review Focus

- `key.properties` present but `storeFile` points at a missing keystore → the release build fails
  naming the file; it must never fall back to the debug key silently (Task 3, Step 6).
- The Arabic label survives the build byte for byte → `aapt2 dump badging` prints `الجنزوري`, not
  mojibake or `oil` (Task 2, Step 6).
- A stale `build/` from the old package → verify identity only after `flutter clean` (Task 2, Step 5).
- An old `com.example.oil` install on a phone stays beside the new app → the PR body says to uninstall
  it (Task 6, Step 6).
- #6 keeps moving after this branch is checked → re-run the merge check right before opening the PR
  (Task 6, Step 3), and again before merging.

---

### Task 1: Delete the iOS, web and desktop targets

**Files:**
- Delete: `ios/`, `web/`, `linux/`, `macos/`, `windows/` (105 tracked files)
- Modify: `.metadata`

**Interfaces:**
- Consumes: nothing.
- Produces: an Android-only project; later tasks build only `apk`.

- [ ] **Step 1: Record the baseline**

Run: `flutter analyze && flutter test 2>&1 | tail -1`
Expected: `No issues found!` and `All tests passed!` (364 tests).

- [ ] **Step 2: Delete the platform folders**

```bash
cd /Users/sameh/Documents/flutter_projects/oil-7
git rm -r -q ios web linux macos windows
rm -rf ios web linux macos windows
```

The `rm -rf` clears untracked generated files (`ios/Flutter/Generated.xcconfig`,
`macos/Flutter/ephemeral/`) that `git rm` leaves behind.

- [ ] **Step 3: Trim `.metadata`**

Replace the `migration:` section so only `root` and `android` remain and the iOS unmanaged file goes:

```yaml
# Tracks metadata for the flutter migrate command
migration:
  platforms:
    - platform: root
      create_revision: ee80f08bbf97172ec030b8751ceab557177a34a6
      base_revision: ee80f08bbf97172ec030b8751ceab557177a34a6
    - platform: android
      create_revision: ee80f08bbf97172ec030b8751ceab557177a34a6
      base_revision: ee80f08bbf97172ec030b8751ceab557177a34a6

  # User provided section

  # List of Local paths (relative to this file) that should be
  # ignored by the migrate tool.
  #
  # Files that are not part of the templates will be ignored by default.
  unmanaged_files:
    - 'lib/main.dart'
```

- [ ] **Step 4: Verify**

Run: `ls; flutter analyze && flutter test 2>&1 | tail -1 && flutter build apk --debug 2>&1 | tail -1`
Expected: no `ios web linux macos windows` in `ls`; `No issues found!`; `All tests passed!`;
`✓ Built build/app/outputs/flutter-apk/app-debug.apk`.

- [ ] **Step 5: Commit**

```bash
git add -A .metadata ios web linux macos windows
git commit -m "Drop the iOS, web and desktop targets

oil ships on Android only. .metadata keeps root and android.

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 2: Give the Android app its identity

**Files:**
- Modify: `android/app/build.gradle.kts` (namespace, `applicationId`, the application-ID TODO)
- Move: `android/app/src/main/kotlin/com/example/oil/MainActivity.kt` →
  `android/app/src/main/kotlin/com/flutterknights/oil/MainActivity.kt`
- Modify: `android/app/src/main/AndroidManifest.xml:3`

**Interfaces:**
- Consumes: Task 1's Android-only tree.
- Produces: package `com.flutterknights.oil`; Task 3 edits the same `build.gradle.kts`.

- [ ] **Step 1: Write the failing check**

```bash
flutter build apk --debug >/dev/null && $BT/aapt2 dump badging build/app/outputs/flutter-apk/app-debug.apk | grep -E "^package:|^application-label:"
```

Expected now (wrong): `package: name='com.example.oil' …` and `application-label:'oil'`.

- [ ] **Step 2: Change the namespace and application ID**

In `android/app/build.gradle.kts`, set `namespace = "com.flutterknights.oil"`, and replace

```kotlin
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.oil"
```

with

```kotlin
        applicationId = "com.flutterknights.oil"
```

- [ ] **Step 3: Move `MainActivity`**

```bash
mkdir -p android/app/src/main/kotlin/com/flutterknights/oil
git mv android/app/src/main/kotlin/com/example/oil/MainActivity.kt android/app/src/main/kotlin/com/flutterknights/oil/MainActivity.kt
rmdir -p android/app/src/main/kotlin/com/example/oil 2>/dev/null || true
```

Then the file reads:

```kotlin
package com.flutterknights.oil

import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity()
```

- [ ] **Step 4: Set the launcher label**

`android/app/src/main/AndroidManifest.xml` line 3: `android:label="oil"` → `android:label="الجنزوري"`.

- [ ] **Step 5: Clean build**

Run: `flutter clean >/dev/null && flutter pub get >/dev/null && flutter build apk --debug 2>&1 | tail -1`
Expected: `✓ Built build/app/outputs/flutter-apk/app-debug.apk`.

- [ ] **Step 6: Re-run the check**

```bash
$BT/aapt2 dump badging build/app/outputs/flutter-apk/app-debug.apk | grep -E "^package:|^application-label:|launchable-activity"
```

Expected: `package: name='com.flutterknights.oil' …`, `application-label:'الجنزوري'`,
`launchable-activity: name='com.flutterknights.oil.MainActivity' …`.

- [ ] **Step 7: Verify the suite and commit**

Run: `flutter analyze && flutter test 2>&1 | tail -1` — expected clean and `All tests passed!`.

```bash
git add -A android
git commit -m "Name the Android app com.flutterknights.oil, labelled الجنزوري

The org issue #1 named. The full shop name is cut off under an icon.

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 3: Sign release builds with the key in `key.properties`

**Files:**
- Modify: `android/app/build.gradle.kts`

**Interfaces:**
- Consumes: Task 2's `build.gradle.kts`.
- Produces: `android/key.properties` with `storeFile`, `storePassword`, `keyAlias`, `keyPassword`
  (documented in Task 5's README).

- [ ] **Step 1: Record today's release signer**

```bash
flutter build apk --release 2>&1 | tail -1 && $BT/apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk | grep "certificate DN"
```

Expected: `Signer #1 certificate DN: C=US, O=Android, CN=Android Debug`.

- [ ] **Step 2: Write the signing config**

`android/app/build.gradle.kts` becomes (the identity lines are Task 2's):

```kotlin
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) keystorePropertiesFile.inputStream().use { load(it) }
}

android {
    namespace = "com.flutterknights.oil"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.flutterknights.oil"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
```

- [ ] **Step 3: Without `key.properties`, release falls back to debug**

Run Step 1's command again.
Expected: the build succeeds and the DN is still `CN=Android Debug`.

- [ ] **Step 4: Make a throwaway key**

```bash
keytool -genkeypair -keystore $SCRATCH/throwaway.jks -storepass throwaway -keypass throwaway \
  -alias upload -keyalg RSA -keysize 2048 -validity 1 -dname "CN=Oil Throwaway" 2>/dev/null
printf 'storeFile=%s\nstorePassword=throwaway\nkeyAlias=upload\nkeyPassword=throwaway\n' "$SCRATCH/throwaway.jks" > android/key.properties
git status --short android
```

Expected: `git status` prints nothing — `android/.gitignore` ignores `key.properties`.

- [ ] **Step 5: With `key.properties`, release uses that key**

Run Step 1's command again.
Expected: `Signer #1 certificate DN: CN=Oil Throwaway`.

- [ ] **Step 6: A missing keystore fails the build**

```bash
printf 'storeFile=%s\nstorePassword=throwaway\nkeyAlias=upload\nkeyPassword=throwaway\n' "$SCRATCH/missing.jks" > android/key.properties
flutter build apk --release 2>&1 | grep -iE "keystore|not found|FAILED" | head -3
```

Expected: the build fails, naming `missing.jks` (AGP: `Keystore file '…/missing.jks' not found for
signing config 'release'`). It must not produce a debug-signed APK.

- [ ] **Step 7: Clean up and commit**

```bash
rm android/key.properties $SCRATCH/throwaway.jks
git status --short
git add android/app/build.gradle.kts
git commit -m "Sign release builds with the key in android/key.properties

Without the file, release builds keep the debug key so flutter run
--release and CI still work. A file naming a missing keystore fails
the build instead of falling back.

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

Expected before `git add`: only `android/app/build.gradle.kts` modified.

---

### Task 4: Check every PR in CI

**Files:**
- Create: `.github/workflows/ci.yml`

**Interfaces:**
- Consumes: Tasks 1–3 (an Android-only project that builds a debug APK).
- Produces: a `CI / check` status on every PR; Task 6 waits on it.

- [ ] **Step 1: Write the workflow**

```yaml
name: CI

on:
  push:
    branches: [main]
  pull_request:

concurrency:
  group: ci-${{ github.ref }}
  cancel-in-progress: true

jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: actions/setup-java@v6
        with:
          distribution: temurin
          java-version: '17'
          cache: gradle
      - uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.44.6'
          channel: stable
          cache: true
      - run: flutter pub get
      - run: flutter analyze
      - run: flutter test
      - run: flutter build apk --debug
```

- [ ] **Step 2: Check it parses and names the right steps**

```bash
python3 -c "import yaml; w = yaml.safe_load(open('.github/workflows/ci.yml')); print([s.get('run', s.get('uses')) for s in w['jobs']['check']['steps']])"
```

Expected: the seven steps, in order. The real check is the green run in Task 6.

- [ ] **Step 3: Commit**

```bash
git add .github/workflows/ci.yml
git commit -m "Run analyze, test and a debug APK build in CI

On every PR and every push to main, on Flutter 3.44.6 and Java 17. A
newer run on the same ref cancels the older one.

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 5: Write the README

**Files:**
- Modify: `README.md` (today one line, `# oil`)

**Interfaces:**
- Consumes: Task 3's `key.properties` keys, Task 4's CI steps.
- Produces: nothing code depends on.

- [ ] **Step 1: Write it**

````markdown
# oil

An Arabic-first Android app for El Ganzory, an Egyptian oil shop.

## Prerequisites

- Flutter 3.44.6 (stable), which brings Dart 3.12.2
- JDK 17 or newer — Android Studio's bundled JDK works
- The Android SDK, and a phone or an emulator

## Run

```bash
flutter pub get
flutter run
```

## Check

```bash
flutter analyze
flutter test
```

Both must be clean before a push; CI runs them on every pull request.

## Release builds

`flutter build apk --release` signs with the debug key until a release key exists. To add one:

1. Create a keystore outside the repo, and back it up: every update to a published app must be
   signed with the same key.

   ```bash
   keytool -genkeypair -v -keystore ~/oil-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

2. Create `android/key.properties`. `keytool` asks for one password; it goes in both password lines:

   ```properties
   storeFile=/Users/<you>/oil-upload.jks
   storePassword=<keystore password>
   keyAlias=upload
   keyPassword=<keystore password>
   ```

Release builds then use that key. If `storeFile` names a missing file, the build fails rather than
falling back to the debug key. `key.properties`, `*.jks` and `*.keystore` are git-ignored; never
commit them.

## CI

`.github/workflows/ci.yml` runs `flutter pub get`, `flutter analyze`, `flutter test` and
`flutter build apk --debug` on every pull request and every push to `main`, on Flutter 3.44.6 and
Java 17.
````

- [ ] **Step 2: Check every command in it ran in Tasks 1–4**

`flutter pub get`, `flutter analyze`, `flutter test`, `flutter build apk --release`, `keytool
-genkeypair` and the `key.properties` keys all appear in Tasks 1–4. No new command.

- [ ] **Step 3: Commit**

```bash
git add README.md
git commit -m "Write the README: setup, checks, release key and CI

Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 6: Verify, review and open the PR

**Files:**
- Create: `docs/review/2026-10-04-issue-7-code-review.md` (and `…-simplify.md` if the user wants it)

- [ ] **Step 1: Full local check**

```bash
flutter analyze && flutter test 2>&1 | tail -1 && flutter build apk --debug 2>&1 | tail -1 && flutter build apk --release 2>&1 | tail -1
git diff --stat origin/main -- CLAUDE.md lib test pubspec.yaml pubspec.lock
```

Expected: all clean; the `git diff` prints nothing.

- [ ] **Step 2: Run on a device**

`flutter devices`. With a phone attached, `flutter run -d <id> --release`; otherwise start an emulator
(`flutter emulators --launch <id>`) and run on it. Check: the app opens, and «الجنزوري» sits under the
icon in the launcher.

- [ ] **Step 3: Check the merge with #6**

```bash
git merge-tree --write-tree --name-only HEAD 6-data-layer-local-database-models-and-repositories
echo "exit $?"
```

Expected: one tree hash and `exit 0`. Exit 1 lists the conflicting files; fix them before going on.

- [ ] **Step 4: Review**

Run the code review on the branch (fresh agents, one per angle, each finding challenged). Fix what it
confirms, write the report to `docs/review/2026-10-04-issue-7-code-review.md`, commit. Ask the user in
one line whether to run `/simplify` too.

- [ ] **Step 5: Push**

```bash
git push -u origin 7-release-readiness-ci-android-identity-and-signing-platform-trim
```

- [ ] **Step 6: Open the PR**

```bash
gh pr create --base main --title "Release readiness: CI, Android identity and signing, platform trim" --body-file <body>
```

The body: what changed (one line per task), the "After #6 merges" list from the spec, "Closes #7",
and "An installed `com.example.oil` build stays beside the new app; uninstall it by hand."

- [ ] **Step 7: Wait for CI**

Run: `gh pr checks --watch`
Expected: `check` passes. A failure is fixed on the branch and pushed; nothing merges. Stop at
"ready to merge — your call".
