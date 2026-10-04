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
