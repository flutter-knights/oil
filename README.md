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

Both must be clean before a push. CI (`.github/workflows/ci.yml`) runs them on every pull request
and every push to `main`.

## Release builds

A release build (`flutter build apk --release` or `flutter build appbundle`) needs a release key and
fails without `android/key.properties`; it never falls back to the debug key. To make one:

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

Release builds then use that key, and fail if `storeFile` names a missing file. `key.properties`,
`*.jks` and `*.keystore` are git-ignored; never commit them.

The manifest declares `INTERNET` for every build type, so a release reaches Google Drive.

## Google Drive backup

Backup keeps copies of the database in a hidden folder of the shop's Google Drive. Google lets
the app reach Drive only once a Google Cloud project knows its package name and signing keys. In
the [Google Cloud console](https://console.cloud.google.com/):

1. Create a project and enable the Google Drive API.
2. Configure the OAuth consent screen: External, with the scope
   `https://www.googleapis.com/auth/drive.appdata`. Publishing it to production needs the Branding
   page filled: app name `El Ganzory`, a support email, the home page
   `https://flutter-knights.github.io/oil-privacy/`, the privacy policy
   `https://flutter-knights.github.io/oil-privacy/privacy.html` and the authorized domain
   `flutter-knights.github.io`. Both pages live in the public repo
   [`flutter-knights/oil-privacy`](https://github.com/flutter-knights/oil-privacy). The scope is
   not sensitive, so no verification is needed. A consent screen left in Testing loses its
   access after seven days; this one is in production.
3. Create an Android OAuth client for `com.flutterknights.oil` with the debug key's SHA-1, which
   this prints (`CD:45:19:53:0A:3F:56:E8:BB:DD:11:3F:A6:A2:5D:E5:2C:4E:93:91` on the machine
   that built the first one):

   ```bash
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android
   ```

   Then a second Android client with the release key's SHA-1
   (`FC:6F:37:74:A2:8B:B1:31:BB:58:59:B8:18:81:0E:E9:09:2E:BC:9B` for `~/oil-upload.jks`):

   ```bash
   keytool -list -v -keystore ~/oil-upload.jks -alias upload
   ```

   An app installed from Google Play is signed again with Google's own key, so add a third client
   with the SHA-1 under Play Console → Setup → App signing → App signing key certificate.

The app only asks Google for access to its Drive folder and never signs in, so there is no Web
client, no `google-services.json` and no `--dart-define`. The phone needs Google Play services
and a Google account.

## Google Play

Not published yet. What is ready: the upload key (`~/oil-upload.jks`), `targetSdkVersion` 36, and
the privacy policy above. The steps, in order:

1. **Account.** Open a [Play Console](https://play.google.com/console) developer account: a
   one-time 25 USD fee and an identity check. A new **personal** account must run a closed test
   with at least 12 testers for 14 days in a row before it can apply for production. An
   **organization** account skips that test but needs a D-U-N-S number for the business, which
   takes days to get.
2. **Track.** For one shop, the **Internal testing** track is enough: up to 100 testers install
   from Play by link and get updates, with no production review and no 12-tester rule. Production
   can come later.
3. **Bundle.** Play takes an app bundle, not an APK. Raise `version:` in `pubspec.yaml` (the
   number after `+` must grow with every upload), then:

   ```bash
   flutter build appbundle --release
   ```

   Upload `build/app/outputs/bundle/release/app-release.aab`.
4. **Play App Signing.** Accept it on the first upload. Play then signs installs with its own key,
   so copy the SHA-1 from Play Console → Test and release → App integrity → App signing key
   certificate and add it in Google Cloud as a third Android OAuth client for
   `com.flutterknights.oil`, as in step 3 of the Drive section. Without it Drive backup fails on
   every phone that installed from Play. Keep `~/oil-upload.jks` and its password backed up:
   Play accepts updates only signed with it.
5. **Store listing.** App name, a short description (80 characters), a full description, a
   512 × 512 icon, a 1024 × 500 feature graphic, at least two phone screenshots, the category
   Business, a contact email and the privacy policy link above.
6. **App content.** Fill each declaration:
   - Data safety: the shop's data stays on the phone; the only data that leaves it is the
     database copy sent to the user's own Google Drive at the user's request.
   - Content rating questionnaire.
   - Target audience: 18 and over.
   - Ads: none.
   - Foreground service: `dataSync`, for the backup that finishes after the app leaves the
     screen. Play may ask for a short video of a backup running.
   - App access: no login.
7. **Release.** Create the internal release, add the shop's Google account as a tester, and open
   the opt-in link on the phone. A phone with an APK signed by a different key must uninstall it
   first, which deletes its data, so back up to Drive before.
