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

## Google Drive backup

Backup keeps copies of the database in a hidden folder of the shop's Google Drive. Google lets
the app reach Drive only once a Google Cloud project knows its package name and signing keys. In
the [Google Cloud console](https://console.cloud.google.com/):

1. Create a project and enable the Google Drive API.
2. Configure the OAuth consent screen: External, with the scope
   `https://www.googleapis.com/auth/drive.appdata`, in Testing with the shop's Google account as
   a test user. Publish it before handing the phone over: a Testing app's access expires after
   seven days.
3. Create an Android OAuth client for `com.flutterknights.oil` with the debug key's SHA-1, which
   this prints (`CD:45:19:53:0A:3F:56:E8:BB:DD:11:3F:A6:A2:5D:E5:2C:4E:93:91` on the machine
   that built the first one):

   ```bash
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android
   ```

   Then a second Android client with the release key's SHA-1:

   ```bash
   keytool -list -v -keystore ~/oil-upload.jks -alias upload
   ```

The app only asks Google for access to its Drive folder and never signs in, so there is no Web
client, no `google-services.json` and no `--dart-define`. The phone needs Google Play services
and a Google account.
