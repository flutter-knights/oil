# Google Drive Backup Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Keep the shop's data safe off the phone: 09's backup card copies the database to the shop's Google Drive
(by tap, and automatically when something changed and the app goes to the background), keeps the newest three,
restores one in place, and home's hero shows when the last copy was made.

**Architecture:** MVVM per `.claude/rules/architecture.md`. A new feature `lib/features/backup/` that imports no other
feature: a local data source (`VACUUM INTO` snapshots, restore by `ATTACH` in one transaction), the app's first remote
data source (Drive v3 through `googleapis` over a private bearer `http.Client`, authorized through `google_sign_in`'s
authorization client only), one repository through `guard`, and an app-scoped hydrated `BackupCubit` provided in
`OilApp`, which also forwards the app's lifecycle. Settings stays a leaf (`SettingsView.extraCards`, filled by the
router); home reads the app-scoped Cubit for its pill.

**Tech Stack:** Flutter 3.44.6, Dart 3.12.2, flutter_bloc 9, hydrated_bloc, dartz, get_it 9.2.1, go_router 18,
drift 2.35.1, google_sign_in 7.2.0, googleapis 17.0.0, connectivity_plus 7.3.2, http 1.6.0, mocktail 1.0.5.

**Spec:** `docs/superpowers/specs/2026-10-10-google-drive-backup-design.md`

## Global Constraints

- No comments and no doc comments in any file you write (global CLAUDE.md). Leave existing comments alone.
- No redundant type annotations; annotate fields, return types and parameters only.
- Exactly four new direct dependencies, `google_sign_in: ^7.2.0`, `googleapis: ^17.0.0`, `connectivity_plus: ^7.3.2`
  and `http: ^1.6.0`, added in Task 1 only; no locked package changes version; no schema change; no Gradle change. The
  only Android change is Task 1's backup rules.
- `lib/features/backup/` imports no other feature. Only `lib/app/app.dart`, `lib/app/routes/app_router.dart`,
  `lib/core/di/dependency_injection.dart` and home (`BackupCubit`, `BackupState`) import it; `lib/features/settings/`
  imports no other feature.
- `package:googleapis/drive/v3.dart` is imported `as drive` in the remote data source and its test; `core/error/
  failures.dart` imports only `ApiRequestError` and `DetailedApiRequestError` from it with `show`.
- No test touches a platform channel for Google or connectivity: mocktail mocks of `GoogleSignIn`,
  `GoogleSignInAuthorizationClient` and `Connectivity`, a `MockClient` for HTTP.
- `AppColors` is the only file with a hex literal; kit only in features; tokens only (`context.colorScheme`/`AppTone`,
  `TS`, `AppSpacing`, `AppRadii`, `AppIcons`).
- Every user-facing string is in `lib/l10n/arb/app_ar.arb` (with an `@` description) and `app_en.arb`; run
  `flutter gen-l10n`; the generated `lib/l10n/gen/` is committed. Only Task 2 edits the ARB files.
- `if (isClosed) return;` after every `await` in a Cubit and first in a stream listener; `close()` cancels every
  subscription.
- Run `dart format` on touched files before each commit; commit messages end with "Refs #24" and the Co-Authored-By
  trailer for the model that wrote the code.
- Do not copy the repo. Task 13 is the only task that builds an APK.

## Review Focus

1. A new or wiped phone: its first «نسخ دلوقتي» asks before uploading when Drive already has copies; no token or
   network error reopens the question; a pause on an unlinked install uploads nothing — pinned in Task 7.
2. Restore with live tabs: every watching query re-emits; the next sale id is above both the copy's and this phone's;
   a broken, short, orphan-row or other-version copy changes nothing — pinned in Tasks 4, 5 and 6.
3. Offline and stale tokens: `[none]` fails before any authorization; one `watchOnline()` subscription per offline
   episode, exactly one retry per `true`; a 401 clears the token and retries once — pinned in Tasks 5 and 7.
4. A write during an upload keeps `pending` — pinned in Task 7.
5. Pruning: a failed upload never prunes; a successful one leaves the newest three; a failed prune is still a success —
   pinned in Tasks 5 and 6.

---

## File map

| File | Responsibility |
|---|---|
| `pubspec.yaml`, `pubspec.lock`, `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/res/xml/data_extraction_rules.xml`, `lib/core/utils/app_format.dart` | the packages; Auto Backup off; `fileStamp` |
| `lib/l10n/arb/app_{ar,en}.arb`, `lib/l10n/gen/` | the 26 backup strings |
| `lib/core/error/failures.dart`, `lib/core/presentation/utils/enum_localization.dart` | the three new failures and the mappings |
| `lib/features/backup/model/backup_copy.dart`, `data/backup_local_data_source.dart` | snapshots and restore |
| `lib/features/backup/data/backup_remote_data_source.dart`, `data/backup_repository.dart` | Drive; the repository |
| `lib/features/backup/view_model/backup_{state,cubit}.dart` | the hydrated app-scoped ViewModel |
| `lib/features/backup/backup_di.dart`, `lib/core/di/dependency_injection.dart`, `lib/app/app.dart` | DI, the provider and the lifecycle listener |
| `lib/features/backup/view/widgets/{backup_text,backup_copies_sheet,restore_confirm_sheet,found_copies_sheet}.dart` | the wording and the three sheets |
| `lib/features/backup/view/widgets/backup_card.dart` | 09's card |
| `lib/features/settings/view/settings_view.dart`, `lib/app/routes/app_router.dart` | `extraCards` and the router filling it |
| `lib/features/home/view/widgets/{home_header,backup_status_chip}.dart`, `view/home_view.dart` | home's pill |
| `test/support/backup.dart` | `sampleCopy`, `MockBackupLocalDataSource`, `MockBackupRemoteDataSource`, `MockBackupRepository`, `FakeBackupCubit`, `MockGoogleSignIn`, `MockAuthorizationClient`, `MockConnectivity`, `RecordingClient` |
| `CLAUDE.md`, `.claude/rules/{architecture,state-management-patterns,localization,theming,widgets}.md`, `docs/review/2026-10-03-row-7-widget-audit.md`, `docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md`, `README.md` | the docs and the Google Cloud setup |

---

### Task 1: Packages, Auto Backup off and `fileStamp`

**Files:**
- Modify: `pubspec.yaml`, `pubspec.lock` (both through `flutter pub add`, never by hand),
  `android/app/src/main/AndroidManifest.xml`, `lib/core/utils/app_format.dart`
- Create: `android/app/src/main/res/xml/data_extraction_rules.xml`
- Test: `test/core/utils/app_format_test.dart` (extend)

No strings change in Task 1, and the ARB files are not touched. No file imports the four packages until Task 3
(`failures.dart`); Task 5's remote data source is the first to call them.

**Interfaces:**
- Consumes: `pubspec.yaml` as it is (`dartz: ^0.10.1` first in `dependencies`, `go_router: ^18.0.0` then
  `hydrated_bloc: ^11.0.0`); `pubspec.lock` with `http` 1.6.0 as a transitive dependency; the manifest's
  `<application>` with `android:label`, `android:name` and `android:icon` and nothing about backup; no
  `android/app/src/main/res/xml/` folder; `AppFormat` as it is: every pattern a `static const _…Pattern`, the last
  `_fileDatePattern`, and `fileDate` the last public method before `_resolve`; in the test,
  `setUpAll(initializeDateFormatting)` and the `fileDate` test last.
- Produces:
  - `connectivity_plus: ^7.3.2`, `google_sign_in: ^7.2.0`, `googleapis: ^17.0.0` and `http: ^1.6.0` in
    `dependencies`, locked at 7.3.2, 7.2.0, 17.0.0 and 1.6.0.
  - `<application … android:allowBackup="false" android:dataExtractionRules="@xml/data_extraction_rules">` and
    `res/xml/data_extraction_rules.xml`.
  - `static String fileStamp(DateTime value)` on `AppFormat` → «2026-10-10_09-14-00» for
    `DateTime.utc(2026, 10, 10, 9, 14)` and for its `toLocal()`. Task 5 names each Drive copy
    `oil_${AppFormat.fileStamp(DateTime.now())}.sqlite` with it.

How it behaves (spec D3, Base, Packages):
- **The packages.** `google_sign_in` authorizes Drive (D2), `googleapis` talks to Drive v3 (D3), `connectivity_plus`
  answers whether a radio is up (D6), and `http` carries the private bearer client (Task 5). The settled
  `extension_google_sign_in_as_googleapis_auth` is not added: its client leaks an `IOClient` and has no timeout seam
  (spec Packages). The lock gains 12 packages and moves none: `google_sign_in` 7.2.0 with `_android` 7.2.17, `_ios`
  6.3.6, `_web` 1.1.3, `_platform_interface` 3.1.0 and `google_identity_services_web` 0.3.3+1; `googleapis` 17.0.0
  with `_discoveryapis_commons` 1.0.8; `connectivity_plus` 7.3.2 with `_platform_interface` 2.1.0, `nm` 0.6.0 and
  `dbus` 0.8.0 (Linux only). `http` stays 1.6.0 and only turns from transitive to direct, which is the lock's one `-`
  line. A `-    version` line in the lock diff is a stop.
- **Auto Backup off.** targetSdk is 36 and the manifest sets neither attribute today, so Android backs up
  `app_flutter`, where `oil.sqlite` and the Hive box holding `BackupCubit`'s `linked` both live. A reinstall would
  restore a day-old database with `linked: true`, upload it as the newest copy and prune a real one (spec D7).
  `allowBackup="false"` stops cloud backup; from API 31 it no longer stops device-to-device transfer, hence the rules
  file, which excludes `root`, `file`, `database` and `sharedpref` under both `<cloud-backup>` and
  `<device-transfer>`. The language no longer survives a reinstall either; it reseeds Arabic. The build never
  checks a `domain` or `path` (the backup agent parses the file on the device), so `xmllint` checks only that both
  files are well formed; Task 13's debug APK proves the manifest merge, and its phone checklist the transfer.
- **`fileStamp`** formats `value.toUtc()` with `yyyy-MM-dd_HH-mm-ss` in `en`: Drive's `createdTime` is UTC, Egypt's
  DST repeats an hour each October, and nobody sees the name. `_` and `-` are not pattern letters, so they stay
  literals. The pattern sits with the others as `_fileStampPattern`, as the file keeps every pattern; the spec's
  snippet inlines it. The `toLocal()` case is a real round trip on a machine in Cairo (EEST, +3, on 2026-10-10) and
  trivially equal on CI's UTC runner.

- [ ] **Step 1: Add the packages**

Run: `flutter pub add google_sign_in:^7.2.0 googleapis:^17.0.0 connectivity_plus:^7.3.2 http:^1.6.0`
Expected: in alphabetical order, twelve `+` lines (`+ _discoveryapis_commons 1.0.8`, `+ connectivity_plus 7.3.2`,
`+ connectivity_plus_platform_interface 2.1.0`, `+ dbus 0.8.0`, `+ google_identity_services_web 0.3.3+1`,
`+ google_sign_in 7.2.0`, `+ google_sign_in_android 7.2.17`, `+ google_sign_in_ios 6.3.6`,
`+ google_sign_in_platform_interface 3.1.0`, `+ google_sign_in_web 1.1.3`, `+ googleapis 17.0.0`, `+ nm 0.6.0`) with
`  http 1.6.0 (from transitive dependency to direct dependency)` between `googleapis` and `nm`, then
`Changed 13 dependencies!`.
`pubspec.yaml`'s `dependencies` now read

```yaml
dependencies:
  connectivity_plus: ^7.3.2
  dartz: ^0.10.1
  dio: ^5.11.0
  drift: ^2.35.1
  drift_flutter: ^0.3.1
  equatable: ^3.0.0
  excel_plus: ^2.27.1
  flutter:
    sdk: flutter
  flutter_bloc: ^9.1.1
  flutter_localizations:
    sdk: flutter
  get_it: ^9.2.1
  go_router: ^18.0.0
  google_sign_in: ^7.2.0
  googleapis: ^17.0.0
  http: ^1.6.0
  hydrated_bloc: ^11.0.0
  intl: ^0.20.2
  path_provider: ^2.1.6
  pdf: ^3.13.1
  printing: ^5.15.1
  share_plus: ^13.3.1
  sqlite3: ^3.5.2
  url_launcher: ^6.3.2
```

Run: `git diff --stat pubspec.lock`
Expected: `1 file changed, 97 insertions(+), 1 deletion(-)`.

Run: `git diff pubspec.lock | grep -E '^\+  [a-z0-9_]+:$'`
Expected: exactly `+  _discoveryapis_commons:`, `+  connectivity_plus:`, `+  connectivity_plus_platform_interface:`,
`+  dbus:`, `+  google_identity_services_web:`, `+  google_sign_in:`, `+  google_sign_in_android:`,
`+  google_sign_in_ios:`, `+  google_sign_in_platform_interface:`, `+  google_sign_in_web:`, `+  googleapis:` and
`+  nm:`.

Run: `git diff pubspec.lock | grep '^-' | grep -v '^---'`
Expected: exactly `-    dependency: transitive`: `http`'s, now `"direct main"`.

Run: `git diff pubspec.lock | grep '^-    version'`
Expected: no output: nothing already locked moved.

- [ ] **Step 2: Turn Android's Auto Backup off**

`android/app/src/main/AndroidManifest.xml`: replace

```xml
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher">
```

with

```xml
        android:name="${applicationName}"
        android:icon="@mipmap/ic_launcher"
        android:allowBackup="false"
        android:dataExtractionRules="@xml/data_extraction_rules">
```

Create `android/app/src/main/res/xml/data_extraction_rules.xml`:

```xml
<?xml version="1.0" encoding="utf-8"?>
<data-extraction-rules>
    <cloud-backup>
        <exclude domain="root" path="." />
        <exclude domain="file" path="." />
        <exclude domain="database" path="." />
        <exclude domain="sharedpref" path="." />
    </cloud-backup>
    <device-transfer>
        <exclude domain="root" path="." />
        <exclude domain="file" path="." />
        <exclude domain="database" path="." />
        <exclude domain="sharedpref" path="." />
    </device-transfer>
</data-extraction-rules>
```

Run: `xmllint --noout android/app/src/main/AndroidManifest.xml android/app/src/main/res/xml/data_extraction_rules.xml`
Expected: no output.

- [ ] **Step 3: Write the failing test**

`test/core/utils/app_format_test.dart`: replace

```dart
  test('fileDate joins a zero-padded day, month and year with hyphens', () {
    expect(AppFormat.fileDate(DateTime(2026, 9, 5, 23, 59)), '05-09-2026');
    expect(AppFormat.fileDate(DateTime(2026, 12, 31)), '31-12-2026');
  });
}
```

with

```dart
  test('fileDate joins a zero-padded day, month and year with hyphens', () {
    expect(AppFormat.fileDate(DateTime(2026, 9, 5, 23, 59)), '05-09-2026');
    expect(AppFormat.fileDate(DateTime(2026, 12, 31)), '31-12-2026');
  });

  test('fileStamp writes the moment in UTC, whatever the zone', () {
    final moment = DateTime.utc(2026, 10, 10, 9, 14);

    expect(AppFormat.fileStamp(moment), '2026-10-10_09-14-00');
    expect(AppFormat.fileStamp(moment.toLocal()), '2026-10-10_09-14-00');
  });
}
```

- [ ] **Step 4: Run it to see it fail**

Run: `flutter test test/core/utils/app_format_test.dart`
Expected: the file fails to load with `Error: Member not found: 'AppFormat.fileStamp'.` at its two uses, then
`Some tests failed.`

- [ ] **Step 5: `fileStamp`** — `lib/core/utils/app_format.dart`

Replace

```dart
  static const _fileDatePattern = 'dd-MM-yyyy';
```

with

```dart
  static const _fileDatePattern = 'dd-MM-yyyy';
  static const _fileStampPattern = 'yyyy-MM-dd_HH-mm-ss';
```

and replace

```dart
  static String fileDate(DateTime value) =>
      DateFormat(_fileDatePattern, 'en').format(value);
```

with

```dart
  static String fileDate(DateTime value) =>
      DateFormat(_fileDatePattern, 'en').format(value);

  static String fileStamp(DateTime value) =>
      DateFormat(_fileStampPattern, 'en').format(value.toUtc());
```

- [ ] **Step 6: Run the test to see it pass**

Run: `flutter test test/core/utils/app_format_test.dart`
Expected: `+22: All tests passed!` (21 before, and the new one).

- [ ] **Step 7: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1137: All tests passed!` (1136 before this task, and its 1).

- [ ] **Step 8: Format and commit**

```bash
dart format lib/core/utils/app_format.dart test/core/utils/app_format_test.dart
git add pubspec.yaml pubspec.lock android/app/src/main/AndroidManifest.xml android/app/src/main/res/xml/data_extraction_rules.xml lib/core/utils/app_format.dart test/core/utils/app_format_test.dart
git commit -m "Add the backup packages, turn Auto Backup off and add fileStamp" -m "google_sign_in 7.2.0, googleapis 17.0.0 and connectivity_plus 7.3.2 join the dependencies, and http 1.6.0, already locked, becomes direct; the lock gains their 12 packages and nothing locked moves. The manifest turns Android's Auto Backup off and data_extraction_rules.xml excludes every domain from cloud backup and device transfer, so a reinstall starts empty instead of restoring a stale database. AppFormat.fileStamp names a Drive copy in UTC («2026-10-10_09-14-00»)." -m "Refs #24" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 2: Backup strings

**Files:**
- Modify: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb` (then `flutter gen-l10n`; the generated `lib/l10n/gen/`
  is committed)
- Test: `test/features/backup/backup_strings_test.dart` (new)

No widget reads the new keys until Task 3 (the failures' wording), Task 9 (the sheets), Task 10 (the card) and Task 12
(the pill).

**Interfaces:**
- Consumes: the ARB files as they are: `exportUnitPrice` is the last entry of both; no key starts with `backup` or
  `restore`, and neither `networkError` nor `googleAccountError` exists. `cancel`, `loading`, `genericError`,
  `databaseError`, `dayToday` and `dayYesterday` exist and are reused, not added.
- Produces:
  - 26 members, in the spec's "Strings" order: getters `backupTitle`; `String backupLast(String when)`;
    `String backupDayTime(String day, String time)`; getters `backupNever`, `backupRunning`, `backupRestoring`,
    `backupWaiting`, `backupFailedLine`, `backupNote`, `backupNow`, `backupRestore`, `backupDone`, `backupRestored`,
    `backupChoose`, `backupNoCopies`, `restoreConfirmTitle`, `restoreConfirmBody`, `restorePendingWarning`,
    `backupFoundTitle`; `String backupFoundBody(String when)`; getter `backupThisPhone`;
    `String backupPill(String when)`; getters `networkError`, `googleAccountError`, `backupIncompatible`,
    `backupInvalid`.
  - After this task `backupInvalid` is the last entry of both ARB files: `app_ar.arb` ends with
    `"@backupInvalid": { "description": "Error when a downloaded copy is not a valid backup" }`, `app_en.arb` with
    `"backupInvalid": "This file isn't a valid copy."`. No later task edits them.
  - `test/features/backup/backup_strings_test.dart` with four tests; `test/features/backup/` holds nothing else yet.

What the strings carry (spec "Strings", D2, D8):
- `backupDayTime` is a backup's day, then its time, in both languages; Task 9's `backupWhen` fills it with
  `relativeDay(…)` and `AppFormat.time(at, languageCode)` («النهارده 2:14 م»). `backupLast` puts that on the status
  line, `backupFoundBody` in D7's question; `backupPill` takes the time alone today and `relativeDay` otherwise
  (Task 12). Every placeholder is a `String` with an example, so `gen-l10n` generates plain `String` parameters.
- `backupRunning` and `backupRestoring` end in one U+2026 «…», not three dots, in both languages.
- `networkError` words both `NetworkFailure` and `TimeoutFailure`, `googleAccountError` `UnauthorizedFailure`, and
  `backupIncompatible` and `backupInvalid` the two bad-copy failures (Task 3). `CancelledFailure` says nothing (D8).
- «3» in `backupNote` is `BackupRepository.keptCopies`; Task 7's test pins them together.
- `restoreConfirmTitle` and `restoreConfirmBody` keep their shadda (ترجّع، وتتبدّل): they reach only Flutter text,
  never `pdfText`.

- [ ] **Step 1: Check that no key exists yet**

Run: `grep -E '^  "(backup|restore|networkError|googleAccountError)' lib/l10n/arb/app_ar.arb lib/l10n/arb/app_en.arb`
Expected: no output.

- [ ] **Step 2: Write the failing test** — `test/features/backup/backup_strings_test.dart`

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('the card reads as 09 draws it, with its undrawn lines', () {
    expect(ar.backupTitle, 'النسخ الاحتياطي · Google Drive');
    expect(ar.backupLast('النهارده 2:14 م'), 'آخر نسخة: النهارده 2:14 م');
    expect(ar.backupDayTime('النهارده', '2:14 م'), 'النهارده 2:14 م');
    expect(ar.backupNever, 'لسه ما اتعملتش نسخة');
    expect(ar.backupRunning, 'بيتنسخ دلوقتي…');
    expect(ar.backupRestoring, 'بيسترجع النسخة…');
    expect(ar.backupWaiting, 'هيتنسخ أول ما النت يرجع');
    expect(ar.backupFailedLine, 'آخر محاولة نسخ ما نجحتش');
    expect(ar.backupNote, 'بيحتفظ بآخر 3 نسخ · بيكمل لوحده أول ما النت يرجع');
    expect(ar.backupNow, 'نسخ دلوقتي');
    expect(ar.backupRestore, 'استرجاع نسخة');
  });

  test('the outcomes, the sheets and the pill read in Arabic', () {
    expect(ar.backupDone, 'اتعملت نسخة احتياطية');
    expect(ar.backupRestored, 'اترجعت النسخة');
    expect(ar.backupChoose, 'اختار نسخة');
    expect(ar.backupNoCopies, 'مفيش نسخ على حساب جوجل ده');
    expect(ar.restoreConfirmTitle, 'ترجّع النسخة دي؟');
    expect(
      ar.restoreConfirmBody,
      'كل بيانات المحل اللي على الموبايل ده هتتمسح وتتبدّل ببيانات النسخة دي.',
    );
    expect(
      ar.restorePendingWarning,
      'في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.',
    );
    expect(ar.backupFoundTitle, 'في نسخ على الحساب ده');
    expect(
      ar.backupFoundBody('امبارح 9:30 م'),
      'آخر نسخة: امبارح 9:30 م. لو نسخت الموبايل ده، نسخه هتاخد مكان القديمة.',
    );
    expect(ar.backupThisPhone, 'نسخ الموبايل ده');
    expect(ar.backupPill('2:14 م'), 'آخر نسخة 2:14 م');
  });

  test('the failures read in Arabic', () {
    expect(ar.networkError, 'مفيش نت، اتأكد من الاتصال وحاول تاني');
    expect(ar.googleAccountError, 'ما قدرناش نوصل لحساب جوجل، حاول تاني');
    expect(ar.backupIncompatible, 'النسخة دي معمولة بإصدار تاني من البرنامج');
    expect(ar.backupInvalid, 'الملف ده مش نسخة سليمة');
  });

  test('every backup string has English', () {
    expect(en.backupTitle, 'Backup · Google Drive');
    expect(en.backupLast('Today 2:14 PM'), 'Last backup: Today 2:14 PM');
    expect(en.backupDayTime('Today', '2:14 PM'), 'Today 2:14 PM');
    expect(en.backupNever, 'No backup yet');
    expect(en.backupRunning, 'Backing up…');
    expect(en.backupRestoring, 'Restoring…');
    expect(en.backupWaiting, 'Backs up when the internet is back');
    expect(en.backupFailedLine, "The last backup didn't go through");
    expect(
      en.backupNote,
      'Keeps the last 3 copies · resumes on its own when the internet is back',
    );
    expect(en.backupNow, 'Back up now');
    expect(en.backupRestore, 'Restore a copy');
    expect(en.backupDone, 'Backed up');
    expect(en.backupRestored, 'Copy restored');
    expect(en.backupChoose, 'Choose a copy');
    expect(en.backupNoCopies, 'No copies on this Google account');
    expect(en.restoreConfirmTitle, 'Restore this copy?');
    expect(
      en.restoreConfirmBody,
      "All the shop's data on this phone will be replaced with this copy's.",
    );
    expect(
      en.restorePendingWarning,
      "This phone has changes that aren't backed up yet; they will be lost.",
    );
    expect(en.backupFoundTitle, 'This account already has copies');
    expect(
      en.backupFoundBody('Yesterday 9:30 PM'),
      'Last copy: Yesterday 9:30 PM. Backing up this phone replaces the old '
      'copies.',
    );
    expect(en.backupThisPhone, 'Back up this phone');
    expect(en.backupPill('2:14 PM'), 'Last backup 2:14 PM');
    expect(en.networkError, 'No internet. Check the connection and try again.');
    expect(
      en.googleAccountError,
      "Couldn't reach the Google account. Try again.",
    );
    expect(
      en.backupIncompatible,
      'This copy was made by another version of the app.',
    );
    expect(en.backupInvalid, "This file isn't a valid copy.");
  });
}
```

- [ ] **Step 3: Run it to see it fail**

Run: `flutter test test/features/backup/backup_strings_test.dart`
Expected: the file fails to load with `Error: The getter 'backupTitle' isn't defined for the type
'AppLocalizations'.` and the same for the other 21 getters, and `Error: The method 'backupLast' isn't defined for the
type 'AppLocalizations'.` and the same for `backupDayTime`, `backupFoundBody` and `backupPill`, at each of their 52
uses, then `Some tests failed.`

- [ ] **Step 4: Add the strings**

`lib/l10n/arb/app_ar.arb`: append the backup keys after the last entry. Replace

```json
  "exportUnitPrice": "سعر الجركن/العبوة",
  "@exportUnitPrice": { "description": "Stock and shortages files column header: the price of one jerrycan or bottle, always Arabic in the file" }
}
```

with

```json
  "exportUnitPrice": "سعر الجركن/العبوة",
  "@exportUnitPrice": { "description": "Stock and shortages files column header: the price of one jerrycan or bottle, always Arabic in the file" },
  "backupTitle": "النسخ الاحتياطي · Google Drive",
  "@backupTitle": { "description": "Title of the settings card that backs the shop's data up to Google Drive" },
  "backupLast": "آخر نسخة: {when}",
  "@backupLast": {
    "description": "Backup card status line: when the last backup was made",
    "placeholders": { "when": { "type": "String", "example": "النهارده 2:14 م" } }
  },
  "backupDayTime": "{day} {time}",
  "@backupDayTime": {
    "description": "A backup's day and its time: today, yesterday or the date, then the time",
    "placeholders": { "day": { "type": "String", "example": "النهارده" }, "time": { "type": "String", "example": "2:14 م" } }
  },
  "backupNever": "لسه ما اتعملتش نسخة",
  "@backupNever": { "description": "Backup card status line before the first backup" },
  "backupRunning": "بيتنسخ دلوقتي…",
  "@backupRunning": { "description": "Backup card status line while a backup runs" },
  "backupRestoring": "بيسترجع النسخة…",
  "@backupRestoring": { "description": "Backup card status line while a copy is restored" },
  "backupWaiting": "هيتنسخ أول ما النت يرجع",
  "@backupWaiting": { "description": "Backup card status line when a backup waits for the internet" },
  "backupFailedLine": "آخر محاولة نسخ ما نجحتش",
  "@backupFailedLine": { "description": "Backup card status line when the last backup attempt failed" },
  "backupNote": "بيحتفظ بآخر 3 نسخ · بيكمل لوحده أول ما النت يرجع",
  "@backupNote": { "description": "Footnote of the backup card: Drive keeps the newest three copies, and a backup retries by itself once the internet is back" },
  "backupNow": "نسخ دلوقتي",
  "@backupNow": { "description": "Button that backs the shop's data up to Google Drive now" },
  "backupRestore": "استرجاع نسخة",
  "@backupRestore": { "description": "Button that restores a copy from Google Drive, on the backup card and its sheets" },
  "backupDone": "اتعملت نسخة احتياطية",
  "@backupDone": { "description": "Snackbar after a backup" },
  "backupRestored": "اترجعت النسخة",
  "@backupRestored": { "description": "Snackbar after a copy is restored" },
  "backupChoose": "اختار نسخة",
  "@backupChoose": { "description": "Title of the sheet listing the copies on Google Drive" },
  "backupNoCopies": "مفيش نسخ على حساب جوجل ده",
  "@backupNoCopies": { "description": "Error when the Google account holds no copy to restore" },
  "restoreConfirmTitle": "ترجّع النسخة دي؟",
  "@restoreConfirmTitle": { "description": "Title of the sheet that confirms restoring a copy" },
  "restoreConfirmBody": "كل بيانات المحل اللي على الموبايل ده هتتمسح وتتبدّل ببيانات النسخة دي.",
  "@restoreConfirmBody": { "description": "What restoring a copy does to this phone's data" },
  "restorePendingWarning": "في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.",
  "@restorePendingWarning": { "description": "Warning on the restore confirmation when this phone has changes no copy holds yet" },
  "backupFoundTitle": "في نسخ على الحساب ده",
  "@backupFoundTitle": { "description": "Title of the sheet a phone's first backup shows when the Google account already holds copies" },
  "backupFoundBody": "آخر نسخة: {when}. لو نسخت الموبايل ده، نسخه هتاخد مكان القديمة.",
  "@backupFoundBody": {
    "description": "Body of that sheet: when the newest copy was made, and what backing this phone up does to the old copies",
    "placeholders": { "when": { "type": "String", "example": "امبارح 9:30 م" } }
  },
  "backupThisPhone": "نسخ الموبايل ده",
  "@backupThisPhone": { "description": "Button on that sheet that backs this phone up anyway" },
  "backupPill": "آخر نسخة {when}",
  "@backupPill": {
    "description": "Pill on the home hero: when the last backup was made, its time today or its day otherwise",
    "placeholders": { "when": { "type": "String", "example": "2:14 م" } }
  },
  "networkError": "مفيش نت، اتأكد من الاتصال وحاول تاني",
  "@networkError": { "description": "Error when there is no internet connection or a request took too long" },
  "googleAccountError": "ما قدرناش نوصل لحساب جوجل، حاول تاني",
  "@googleAccountError": { "description": "Error when the Google account could not be reached or refused access to Drive" },
  "backupIncompatible": "النسخة دي معمولة بإصدار تاني من البرنامج",
  "@backupIncompatible": { "description": "Error when a copy was made by another version of the app" },
  "backupInvalid": "الملف ده مش نسخة سليمة",
  "@backupInvalid": { "description": "Error when a downloaded copy is not a valid backup" }
}
```

`lib/l10n/arb/app_en.arb`: replace

```json
  "exportUnitPrice": "Jerrycan/bottle price"
}
```

with

```json
  "exportUnitPrice": "Jerrycan/bottle price",
  "backupTitle": "Backup · Google Drive",
  "backupLast": "Last backup: {when}",
  "backupDayTime": "{day} {time}",
  "backupNever": "No backup yet",
  "backupRunning": "Backing up…",
  "backupRestoring": "Restoring…",
  "backupWaiting": "Backs up when the internet is back",
  "backupFailedLine": "The last backup didn't go through",
  "backupNote": "Keeps the last 3 copies · resumes on its own when the internet is back",
  "backupNow": "Back up now",
  "backupRestore": "Restore a copy",
  "backupDone": "Backed up",
  "backupRestored": "Copy restored",
  "backupChoose": "Choose a copy",
  "backupNoCopies": "No copies on this Google account",
  "restoreConfirmTitle": "Restore this copy?",
  "restoreConfirmBody": "All the shop's data on this phone will be replaced with this copy's.",
  "restorePendingWarning": "This phone has changes that aren't backed up yet; they will be lost.",
  "backupFoundTitle": "This account already has copies",
  "backupFoundBody": "Last copy: {when}. Backing up this phone replaces the old copies.",
  "backupThisPhone": "Back up this phone",
  "backupPill": "Last backup {when}",
  "networkError": "No internet. Check the connection and try again.",
  "googleAccountError": "Couldn't reach the Google account. Try again.",
  "backupIncompatible": "This copy was made by another version of the app.",
  "backupInvalid": "This file isn't a valid copy."
}
```

Run: `grep -cE '^  "(backup|restore|networkError|googleAccountError)' lib/l10n/arb/app_ar.arb lib/l10n/arb/app_en.arb`
Expected: `lib/l10n/arb/app_ar.arb:26` and `lib/l10n/arb/app_en.arb:26`.

Run: `grep -cE '^  "@(backup|restore|networkError|googleAccountError)' lib/l10n/arb/app_ar.arb`
Expected: `26`: every key has its description.

Run: `flutter gen-l10n`
Expected: regenerates `lib/l10n/gen/app_localizations.dart`, `app_localizations_ar.dart` and
`app_localizations_en.dart` with the 26 members; it prints only the usual note that `l10n.yaml` supplies the
options, and no warning.

Run: `grep -E 'String (backupLast|backupDayTime|backupFoundBody|backupPill)\(' lib/l10n/gen/app_localizations.dart`
Expected: `  String backupLast(String when);`, `  String backupDayTime(String day, String time);`,
`  String backupFoundBody(String when);` and `  String backupPill(String when);`.

Run: `git status --short`
Expected: `M` for the two ARB files and the three generated files, and `?? test/features/backup/`.

- [ ] **Step 5: Run the test to see it pass**

Run: `flutter test test/features/backup/backup_strings_test.dart`
Expected: `+4: All tests passed!`

- [ ] **Step 6: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1141: All tests passed!` (1137 after Task 1, and these 4).

- [ ] **Step 7: Format and commit**

```bash
dart format test/features/backup/backup_strings_test.dart
git add lib/l10n test/features/backup/backup_strings_test.dart
git commit -m "Add the backup strings" -m "Twenty-six keys in Arabic and English: 09's backup card, its status lines and buttons, the outcomes, the copies, confirmation and found-copies sheets, home's «آخر نسخة» pill, and the network, Google account and bad-copy errors. backupLast, backupDayTime, backupFoundBody and backupPill take their day and time as text." -m "Refs #24" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 3: The backup failures

**Files:**
- Modify: `lib/core/error/failures.dart`, `lib/core/presentation/utils/enum_localization.dart`
- Test: `test/core/error/failures_test.dart` (new), `test/core/presentation/utils/enum_localization_test.dart`
  (extend)

No strings change in Task 3: Task 2 added `networkError`, `googleAccountError`, `backupIncompatible` and
`backupInvalid`.

**Interfaces:**
- Consumes: the four packages (Task 1): `GoogleSignInException` and `GoogleSignInExceptionCode`, which
  `package:google_sign_in/google_sign_in.dart` exports with `show` (`google_sign_in.dart:14–15`); `ApiRequestError`
  and `DetailedApiRequestError`, which `package:googleapis/drive/v3.dart` re-exports from `_discoveryapis_commons`
  (`drive/v3.dart:55–64`); `ClientException` from `package:http/http.dart`. Task 2's four failure strings.
  `failures.dart` as it is: `fromException` maps `DioException` and the three database errors, then returns
  `UnknownFailure`; `DatabaseFailure` is the last class. `FailureLocalization` maps `DatabaseFailure` and `_`. The
  localization test's 'failures localize by type' test last.
- Produces:
  - `class CancelledFailure`, `class IncompatibleBackupFailure` and `class InvalidBackupFailure`, each
    `extends Failure` with `const X(super.message)`, after `DatabaseFailure`.
  - `Failure.fromException` in this order: a `Failure` returned as it is; `DioException`; the database errors;
    `GoogleSignInException` → `CancelledFailure` when its code is `canceled` or its description starts with
    `SDK reported an exception: 16:`, else `UnauthorizedFailure`; `DetailedApiRequestError` with status 401 →
    `UnauthorizedFailure`; any other `ApiRequestError` → `ServerFailure`; `TimeoutException` → `TimeoutFailure`;
    `SocketException`, `TlsException` or `ClientException` → `NetworkFailure`; else `UnknownFailure`.
  - `localized`: `NetworkFailure() || TimeoutFailure()` → `networkError`, `UnauthorizedFailure()` →
    `googleAccountError`, `IncompatibleBackupFailure()` → `backupIncompatible`, `InvalidBackupFailure()` →
    `backupInvalid`; `CancelledFailure`, `ServerFailure` and the rest stay `genericError`.

How it behaves (spec Base, D2, D6):
- **A `Failure` passes through.** Tasks 4 and 5 throw what they detect: `NetworkFailure` when
  `checkConnectivity()` reports `[none]`, `UnauthorizedFailure` for a silent `null`, `InvalidBackupFailure` for a
  short download or a bad copy, `IncompatibleBackupFailure` for another `user_version`. Before this branch `guard`
  would turn each into `UnknownFailure`. No code in `lib/` throws a `Failure` today, so nothing else changes.
- **The cancel check.** `google_sign_in_android` 7.2.17 reports a dismissed picker or consent as `unknownError`
  described `SDK reported an exception: <status>: <message>` (`google_sign_in_android.dart:258`); Play's CANCELED is
  status 16 (spec D2, fragile and flagged). Only `canceled` itself and that exact prefix are a cancel: an
  `Authorization failed: …` description holding «16» is still `UnauthorizedFailure`, which the test pins.
- **Drive's errors.** `DetailedApiRequestError extends ApiRequestError`, so the 401 check comes first. A full Drive
  (403) is a `ServerFailure` and reads `genericError` (spec Risks).
- **The network.** `IOClient` wraps a `SocketException` in a `ClientException` that implements `SocketException`
  (`http` 1.6.0 `io_client.dart:27`) and turns an `HttpException` into a plain `ClientException`, but lets a
  `HandshakeException`, a `TlsException`, through (`:226–229`), so all three types are listed. A
  `TimeoutException` comes from Task 5's `requestTimeout`, which `googleapis` does not wrap.
- **Imports.** Every package import uses `show`, as the file's drift and sqlite3 imports do; `ApiRequestError` and
  `DetailedApiRequestError` come from `package:googleapis/drive/v3.dart`, never from `_discoveryapis_commons`, which
  is not a direct dependency (`depend_on_referenced_packages`). `dart:async` and `dart:io` stay whole.
- **The braces are required.** The spec's one-line `if (exception is ApiRequestError) return const
  ServerFailure('Drive error.');` is 81 columns: `dart format` breaks it after the condition, and `flutter analyze`
  then reports `curly_braces_in_flow_control_structures`. It is braced like the `TimeoutException` branch.
- `DioErrorHandler` is unchanged. It already produces `NetworkFailure`, `TimeoutFailure` and `UnauthorizedFailure`,
  which now read the new lines, but nothing in `lib/` builds a `Dio` (`ApiClient` is unbuilt), so no screen changes.
  `guard_test.dart`'s `StateError` → `UnknownFailure` and `SqliteException` → `DatabaseFailure` pass untouched.

- [ ] **Step 1: Write the failing tests**

`test/core/error/failures_test.dart`:

```dart
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart'
    show ApiRequestError, DetailedApiRequestError;
import 'package:http/http.dart' show ClientException;
import 'package:oil/core/error/failures.dart';

void main() {
  test('a failure a data source throws passes through', () {
    const failure = InvalidBackupFailure('Not a copy.');

    expect(Failure.fromException(failure), same(failure));
  });

  test('a dismissed picker or consent is a CancelledFailure', () {
    expect(
      Failure.fromException(
        const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
      ),
      isA<CancelledFailure>(),
    );
    expect(
      Failure.fromException(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.unknownError,
          description: 'SDK reported an exception: 16: Cancelled by user.',
        ),
      ),
      isA<CancelledFailure>(),
    );
  });

  test('any other authorization error is an UnauthorizedFailure', () {
    expect(
      Failure.fromException(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.unknownError,
          description: 'SDK reported an exception: 7: Network error.',
        ),
      ),
      isA<UnauthorizedFailure>(),
    );
    expect(
      Failure.fromException(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.unknownError,
          description: 'Authorization failed: 16: Cancelled.',
        ),
      ),
      isA<UnauthorizedFailure>(),
    );
    expect(
      Failure.fromException(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.uiUnavailable,
        ),
      ),
      isA<UnauthorizedFailure>(),
    );
  });

  test('Drive refusing the token is an UnauthorizedFailure', () {
    expect(
      Failure.fromException(
        DetailedApiRequestError(401, 'Invalid Credentials'),
      ),
      isA<UnauthorizedFailure>(),
    );
  });

  test('any other Drive error is a ServerFailure', () {
    expect(
      Failure.fromException(DetailedApiRequestError(500, 'Backend Error')),
      isA<ServerFailure>(),
    );
    expect(
      Failure.fromException(DetailedApiRequestError(403, 'Storage quota')),
      isA<ServerFailure>(),
    );
    expect(
      Failure.fromException(ApiRequestError('Unable to read the response.')),
      isA<ServerFailure>(),
    );
  });

  test('a request that never answers is a TimeoutFailure', () {
    expect(
      Failure.fromException(TimeoutException('No answer.')),
      isA<TimeoutFailure>(),
    );
  });

  test('a network that cannot reach Drive is a NetworkFailure', () {
    expect(
      Failure.fromException(const SocketException('Failed host lookup.')),
      isA<NetworkFailure>(),
    );
    expect(
      Failure.fromException(const HandshakeException('Bad certificate.')),
      isA<NetworkFailure>(),
    );
    expect(
      Failure.fromException(ClientException('Connection closed.')),
      isA<NetworkFailure>(),
    );
  });
}
```

`test/core/presentation/utils/enum_localization_test.dart`: replace

```dart
    expect(const DatabaseFailure('x').localized(ar), ar.databaseError);
    expect(const DatabaseFailure('x').localized(en), en.databaseError);
    expect(const UnknownFailure('x').localized(ar), ar.genericError);
  });
}
```

with

```dart
    expect(const DatabaseFailure('x').localized(ar), ar.databaseError);
    expect(const DatabaseFailure('x').localized(en), en.databaseError);
    expect(const UnknownFailure('x').localized(ar), ar.genericError);
  });

  test('the backup failures say what went wrong', () {
    final ar = lookupAppLocalizations(const Locale('ar'));
    final en = lookupAppLocalizations(const Locale('en'));

    expect(const NetworkFailure('x').localized(ar), ar.networkError);
    expect(const TimeoutFailure('x').localized(ar), ar.networkError);
    expect(const UnauthorizedFailure('x').localized(ar), ar.googleAccountError);
    expect(
      const IncompatibleBackupFailure('x').localized(ar),
      ar.backupIncompatible,
    );
    expect(const InvalidBackupFailure('x').localized(ar), ar.backupInvalid);
    expect(const NetworkFailure('x').localized(en), en.networkError);
    expect(const TimeoutFailure('x').localized(en), en.networkError);
    expect(const UnauthorizedFailure('x').localized(en), en.googleAccountError);
    expect(
      const IncompatibleBackupFailure('x').localized(en),
      en.backupIncompatible,
    );
    expect(const InvalidBackupFailure('x').localized(en), en.backupInvalid);
  });

  test('a cancelled authorization and a Drive error stay generic', () {
    final ar = lookupAppLocalizations(const Locale('ar'));

    expect(const CancelledFailure('x').localized(ar), ar.genericError);
    expect(const ServerFailure('x').localized(ar), ar.genericError);
  });
}
```

- [ ] **Step 2: Run them to see them fail**

Run each file on its own: given both at once, the second compile error makes `flutter test` report
`The Dart compiler exited unexpectedly.`

Run: `flutter test test/core/error/failures_test.dart`
Expected: the file fails to load with `Error: Method not found: 'InvalidBackupFailure'.` at its one use and
`Error: 'CancelledFailure' isn't a type.` at its two, then `Some tests failed.`

Run: `flutter test test/core/presentation/utils/enum_localization_test.dart`
Expected: the file fails to load with `Error: Couldn't find constructor 'IncompatibleBackupFailure'.` and
`Error: Couldn't find constructor 'InvalidBackupFailure'.` at their two uses each and
`Error: Couldn't find constructor 'CancelledFailure'.` at its one, then `Some tests failed.`

- [ ] **Step 3: The failures** — `lib/core/error/failures.dart`

Replace

```dart
import 'package:dio/dio.dart';
import 'package:drift/drift.dart'
    show DriftWrappedException, InvalidDataException;
import 'package:sqlite3/common.dart' show SqliteException;
```

with

```dart
import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart'
    show DriftWrappedException, InvalidDataException;
import 'package:google_sign_in/google_sign_in.dart'
    show GoogleSignInException, GoogleSignInExceptionCode;
import 'package:googleapis/drive/v3.dart'
    show ApiRequestError, DetailedApiRequestError;
import 'package:http/http.dart' show ClientException;
import 'package:sqlite3/common.dart' show SqliteException;
```

replace

```dart
  factory Failure.fromException(dynamic exception) {
    if (exception is DioException) return DioErrorHandler.handle(exception);
    if (exception is SqliteException ||
        exception is DriftWrappedException ||
        exception is InvalidDataException) {
      return const DatabaseFailure('Database error.');
    }
    return UnknownFailure("Unexpected error occurred.");
  }
```

with

```dart
  factory Failure.fromException(dynamic exception) {
    if (exception is Failure) return exception;
    if (exception is DioException) return DioErrorHandler.handle(exception);
    if (exception is SqliteException ||
        exception is DriftWrappedException ||
        exception is InvalidDataException) {
      return const DatabaseFailure('Database error.');
    }
    if (exception is GoogleSignInException) {
      return exception.code == GoogleSignInExceptionCode.canceled ||
              (exception.description ?? '').startsWith(
                'SDK reported an exception: 16:',
              )
          ? const CancelledFailure('Authorization cancelled.')
          : const UnauthorizedFailure('Google authorization failed.');
    }
    if (exception is DetailedApiRequestError && exception.status == 401) {
      return const UnauthorizedFailure('Drive refused the token.');
    }
    if (exception is ApiRequestError) {
      return const ServerFailure('Drive error.');
    }
    if (exception is TimeoutException) {
      return const TimeoutFailure('Drive timed out.');
    }
    if (exception is SocketException ||
        exception is TlsException ||
        exception is ClientException) {
      return const NetworkFailure('No internet connection.');
    }
    return UnknownFailure("Unexpected error occurred.");
  }
```

and replace

```dart
class DatabaseFailure extends Failure {
  const DatabaseFailure(super.message);
}
```

with

```dart
class DatabaseFailure extends Failure {
  const DatabaseFailure(super.message);
}

class CancelledFailure extends Failure {
  const CancelledFailure(super.message);
}

class IncompatibleBackupFailure extends Failure {
  const IncompatibleBackupFailure(super.message);
}

class InvalidBackupFailure extends Failure {
  const InvalidBackupFailure(super.message);
}
```

- [ ] **Step 4: Their wording** — `lib/core/presentation/utils/enum_localization.dart`

Replace

```dart
    DatabaseFailure() => l10n.databaseError,
    _ => l10n.genericError,
```

with

```dart
    DatabaseFailure() => l10n.databaseError,
    NetworkFailure() || TimeoutFailure() => l10n.networkError,
    UnauthorizedFailure() => l10n.googleAccountError,
    IncompatibleBackupFailure() => l10n.backupIncompatible,
    InvalidBackupFailure() => l10n.backupInvalid,
    _ => l10n.genericError,
```

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/core/error/failures_test.dart`
Expected: `+7: All tests passed!`

Run: `flutter test test/core/presentation/utils/enum_localization_test.dart`
Expected: `+6: All tests passed!` (4 before, and the 2 new).

- [ ] **Step 6: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1150: All tests passed!` (1141 after Task 2, and these 9).

- [ ] **Step 7: Format and commit**

```bash
dart format lib/core/error/failures.dart lib/core/presentation/utils/enum_localization.dart test/core/error/failures_test.dart test/core/presentation/utils/enum_localization_test.dart
git add lib/core/error/failures.dart lib/core/presentation/utils/enum_localization.dart test/core/error/failures_test.dart test/core/presentation/utils/enum_localization_test.dart
git commit -m "Add the backup failures and their wording" -m "CancelledFailure, IncompatibleBackupFailure and InvalidBackupFailure join Failure. fromException passes a Failure a data source throws straight through, reads a dismissed picker (canceled, or Play's status 16 in the description) as CancelledFailure and any other GoogleSignInException as UnauthorizedFailure, Drive's 401 as UnauthorizedFailure and its other errors as ServerFailure, a timeout as TimeoutFailure, and a socket, TLS or client error as NetworkFailure. The network and timeout failures say «مفيش نت»; the Google account, incompatible and invalid copy failures have their own lines." -m "Refs #24" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 4: The copy model and the local data source

**Files:**
- Create: `lib/features/backup/model/backup_copy.dart`, `lib/features/backup/data/backup_local_data_source.dart`
- Test: `test/features/backup/data/backup_local_data_source_test.dart` (new)

No strings change in Task 4, and neither ARB file is touched; `test/support/` is not touched either (Task 5 creates
`test/support/backup.dart`). Nothing registers the new classes yet: Task 8 adds `initBackup()`. `path_provider` and
`sqlite3` are already direct dependencies, so `pubspec.yaml` does not change.

**Interfaces:**
- Consumes: `AppDatabase` (`schemaVersion` 1, `allTables`, `tableUpdates()`, `customStatement`, `customSelect`,
  `transaction`, `markTablesUpdated`, `CustomersCompanion`, `SalesCompanion`, `ProductsCompanion`,
  `SaleLinesCompanion`, `PaymentsCompanion`, `PaymentAllocationsCompanion`, `ExpensesCompanion`, `SettingsCompanion`);
  `InvalidBackupFailure` and `IncompatibleBackupFailure` (Task 3); `getTemporaryDirectory` (`path_provider`); in the
  test, `sqlite3.open` (`package:sqlite3/sqlite3.dart`) and Drift's `TableStatements` (`deleteWhere`, `deleteAll`).
- Produces:
  - `class BackupCopy extends Equatable` with `final String id;`, `final DateTime createdAt;`, `final int size;`,
    `const BackupCopy({required this.id, required this.createdAt, required this.size})`, all three in `props`:
    a copy on Drive, `createdAt` in local time, `size` in bytes. Task 5 maps Drive's files to it and builds
    `sampleCopy`.
  - `class BackupLocalDataSource` with `final AppDatabase db;`, `final Future<Directory> Function() directory;`,
    `const BackupLocalDataSource({required this.db, this.directory = getTemporaryDirectory})`, `Stream<void>
    watchChanges()`, `int get schemaVersion`, `Future<File> snapshot()`, `Future<File> scratchFile()`, `Future<void>
    restore(File file)` and `Future<void> discard(File file)`. It throws and never catches: `restore` throws
    `InvalidBackupFailure` and `IncompatibleBackupFailure` itself, which Task 3's `Failure.fromException` passes
    through, and lets Drift's and SQLite's own errors through for Task 6's `guard`.

How it behaves (spec D4, D5, D6 "Pending", "Backup data"):
- `watchChanges()` maps each `db.tableUpdates()` batch to one event: every Drift write made through the query
  builders, and `markTablesUpdated`. `customStatement` notifies nothing, so a snapshot emits nothing. A new database
  emits once as it opens, because `onCreate` seeds the settings row with `into(settings)`; reopening the file emits
  nothing (probed: 1, then 0). Task 7's `pending` follows this stream.
- `snapshot()` runs `VACUUM INTO ?` into a new `oil_snapshot_<microsecondsSinceEpoch>.sqlite` in `directory()`,
  outside any transaction, while the app keeps its connection and its streams (D4). `VACUUM INTO` refuses a target that
  exists and refuses to run inside a transaction, so every call takes a new name and the method never calls
  `transaction`. Task 6 discards the file after the upload.
- `scratchFile()` returns a new `oil_restore_<microsecondsSinceEpoch>.sqlite` path in the same directory and creates
  nothing; Task 5's `download` writes it.
- `restore(file)` follows D5:
  1. It reads the first 16 bytes; anything but `SQLite format 3\0` throws `InvalidBackupFailure` before `ATTACH`. The
     size check is `download`'s (Task 5).
  2. `ATTACH DATABASE ? AS backup`, outside any transaction. From here a `finally` runs `DETACH DATABASE backup`.
  3. The checks, in order, each throwing before anything changes: `PRAGMA backup.user_version` other than
     `db.schemaVersion`, newer or older, → `IncompatibleBackupFailure`; a `PRAGMA backup.quick_check` row other than
     `ok` (CHECK and NOT NULL breaches) → `InvalidBackupFailure`; any `PRAGMA backup.foreign_key_check` row (an orphan,
     which `quick_check` passes) → `InvalidBackupFailure`; for each of `db.allTables`, the column names in `cid` order
     from `pragma_table_info(<name>, 'backup')` against `'main'` (a missing table has none) → `InvalidBackupFailure`.
  4. One `db.transaction`: `PRAGMA defer_foreign_keys = ON`; `DELETE FROM main.<table>` for every table; `INSERT INTO
     main.<table> SELECT * FROM backup.<table>` for every table; then one `UPDATE main.sqlite_sequence SET seq =
     max(seq, <the copy's seq for that name, or 0>)`. Deferred keys let both loops run in `allTables` order (products
     before the sale lines that reference them) and keep the commit-time check as the backstop; any throw rolls the
     whole transaction back.
  5. After the `DETACH`, `db.markTablesUpdated(db.allTables)`: Drift does not notify for `customStatement`, so this
     re-runs every watching query (04, 02, 06, 07, home, and the settings row behind 09, the hero and the invoice) and
     `watchChanges()` emits once.
- The sequence (Review Focus 2): a delete never lowers `sqlite_sequence`; each `INSERT … SELECT` into an
  AUTOINCREMENT table leaves that table's row at the larger of its seq and the largest id copied, and creates the row
  at 0 when main had none, even when the copy's table is empty (probed, with and without SQLite's transfer
  optimisation); the `UPDATE` then raises every row to the copy's seq. So every next id is above both the copy's and
  this phone's: five live sales and a two-sale copy leave the next sale at 6, and an invoice number this phone printed
  is never issued again.
- `discard(file)` deletes the file when it exists and does nothing when it does not.

How the tests work:
- Each test opens `AppDatabase(NativeDatabase(File('<temp>/oil.sqlite')))` in a new
  `Directory.systemTemp.createTempSync('oil_backup_')`, passes `directory: () async => temp`, and closes the database
  and deletes the folder in `tearDown`. `NativeDatabase` runs the SQLite that `sqlite3` 3.5.2's hook bundles (3.53.4)
  in the test isolate, so `VACUUM INTO`, `ATTACH` and the pragmas run for real.
- `_seed` writes rows into all eight tables through the companions, so the test imports no feature: a product, a
  customer, a debt sale and a cash sale with a line each, a collection allocated to the debt, an expense, and the
  settings row renamed «زيوت التحرير» with a threshold of 5. `_rows` reads every one of `allTables` by `rowid`,
  `_sequences` reads `sqlite_sequence` and `_schemas` reads `PRAGMA database_list`.
- A broken copy is a snapshot of the seeded database edited by `_edit` through raw `sqlite3`, where foreign keys are
  off by default: `DELETE FROM sales WHERE id = 2` (its line stays, an orphan), `PRAGMA user_version = 2`, `UPDATE
  settings SET default_min_sealed = -1` under `PRAGMA ignore_check_constraints = ON`, `ALTER TABLE customers DROP
  COLUMN phone` and `DROP TABLE expenses`. The header case restores a text file.
- `expectRefused` first writes three more sales, so the live database differs from every copy, then pins the rows,
  `sqlite_sequence` and `database_list` (only `main`) unchanged. The failure's type proves where each refusal happens:
  with its check removed, each case fails later as an `SqliteException` or not at all (probed by removing each check):
  the orphan with 787 `FOREIGN KEY constraint failed` at commit, the missing column with `table main.customers has 3
  columns but 2 values were supplied`, the missing table with `no such table: backup.expenses` and the text file with
  26 `file is not a database` on the first pragma, while `user_version` 2 and the CHECK breach restore with no error.
- The restore test opens a `StreamIterator` on the sales and on the settings row before restoring and reads each once
  more after it; without `markTablesUpdated` that second `moveNext` never completes. It also counts `watchChanges()`
  events: exactly one.
- The next-ids test builds its copy on a second `AppDatabase`, the old phone: its second customer deleted (seq 2 over
  one row, raised by the `UPDATE`) and all its expenses deleted (seq 1 over no rows; the live database has no
  `expenses` row in `sqlite_sequence` before the restore). The live database has one customer and five sales.
- `driftRuntimeOptions.dontWarnAboutMultipleDatabases` silences Drift's debug warning about a second `AppDatabase`
  (the snapshot opened to read it back, the old phone); each runs over its own file.
- The `watchChanges` test seeds before it subscribes, so the emission from opening the new database lands before the
  count starts.

- [ ] **Step 1: Write the failing test**

`test/features/backup/data/backup_local_data_source_test.dart`:

```dart
import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart'
    show TableStatements, Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/backup/data/backup_local_data_source.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

Future<int> _addCustomer(AppDatabase database, String name) => database
    .into(database.customers)
    .insert(CustomersCompanion.insert(name: name));

Future<int> _addSale(
  AppDatabase database,
  int customerId, {
  bool isDebt = false,
}) => database
    .into(database.sales)
    .insert(
      SalesCompanion.insert(
        customerId: customerId,
        createdAt: DateTime(2026, 10, 9, 10),
        total: 95000,
        isDebt: isDebt,
        plate: Value(isDebt ? 'س ب ع 2190' : null),
      ),
    );

Future<void> _seed(AppDatabase database) async {
  final product = await database
      .into(database.products)
      .insert(
        ProductsCompanion.insert(
          brand: 'Mobil',
          grade: '5W-30',
          sizeMl: 4000,
          saleMode: 'both',
          cost: 82000,
          wholePrice: const Value(95000),
          literPrice: const Value(26000),
          sealedQty: 12,
          looseMl: 2500,
          minSealed: 3,
        ),
      );
  final customer = await _addCustomer(database, 'محمد');
  final debt = await _addSale(database, customer, isDebt: true);
  final cash = await _addSale(database, customer);
  for (final sale in [debt, cash]) {
    await database
        .into(database.saleLines)
        .insert(
          SaleLinesCompanion.insert(
            saleId: sale,
            productId: product,
            unit: 'whole',
            qty: 1,
            listPrice: 95000,
            unitPrice: 95000,
            costSnapshot: 82000,
          ),
        );
  }
  final payment = await database
      .into(database.payments)
      .insert(
        PaymentsCompanion.insert(
          customerId: customer,
          amount: 40000,
          createdAt: DateTime(2026, 10, 9, 12),
          source: 'collection',
        ),
      );
  await database
      .into(database.paymentAllocations)
      .insert(
        PaymentAllocationsCompanion.insert(
          paymentId: payment,
          saleId: debt,
          amount: 40000,
        ),
      );
  await database
      .into(database.expenses)
      .insert(
        ExpensesCompanion.insert(
          spentAt: DateTime(2026, 10, 9, 13),
          amount: 5000,
          title: const Value('شاي'),
        ),
      );
  await database
      .update(database.settings)
      .write(
        const SettingsCompanion(
          shopName: Value('زيوت التحرير'),
          shopPhone: Value('01000000000'),
          defaultMinSealed: Value(5),
        ),
      );
}

Future<Map<String, List<Map<String, Object?>>>> _rows(
  AppDatabase database,
) async => {
  for (final table in database.allTables)
    table.actualTableName: [
      for (final row
          in await database
              .customSelect(
                'SELECT * FROM ${table.actualTableName} ORDER BY rowid',
              )
              .get())
        row.data,
    ],
};

Future<Map<String, int>> _sequences(AppDatabase database) async => {
  for (final row
      in await database
          .customSelect('SELECT name, seq FROM sqlite_sequence')
          .get())
    row.read<String>('name'): row.read<int>('seq'),
};

Future<List<String>> _schemas(AppDatabase database) async => [
  for (final row in await database.customSelect('PRAGMA database_list').get())
    row.read<String>('name'),
];

void _edit(File file, List<String> statements) {
  final database = sqlite3.open(file.path);
  statements.forEach(database.execute);
  database.close();
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late Directory temp;
  late AppDatabase db;
  late BackupLocalDataSource source;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('oil_backup_');
    db = AppDatabase(NativeDatabase(File('${temp.path}/oil.sqlite')));
    source = BackupLocalDataSource(db: db, directory: () async => temp);
  });
  tearDown(() async {
    await db.close();
    temp.deleteSync(recursive: true);
  });

  Future<File> brokenCopy(List<String> statements) async {
    await _seed(db);
    final copy = await source.snapshot();
    _edit(copy, statements);
    return copy;
  }

  Future<void> expectRefused(File copy, Matcher failure) async {
    for (var i = 0; i < 3; i++) {
      await _addSale(db, 1);
    }
    final rows = await _rows(db);
    final sequences = await _sequences(db);

    await expectLater(source.restore(copy), throwsA(failure));

    expect(await _rows(db), rows);
    expect(await _sequences(db), sequences);
    expect(await _schemas(db), ['main']);
  }

  test('a snapshot holds the rows and user_version 1, in a new file each '
      'time', () async {
    await _seed(db);

    final first = await source.snapshot();
    final second = await source.snapshot();

    expect(first.path, matches(RegExp(r'/oil_snapshot_\d+\.sqlite$')));
    expect(first.parent.path, temp.path);
    expect(second.path, isNot(first.path));
    final copy = AppDatabase(NativeDatabase(first));
    addTearDown(copy.close);
    final version = await copy.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 1);
    expect(source.schemaVersion, 1);
    expect(await _rows(copy), await _rows(db));
  });

  test('watchChanges emits on a write, not on a snapshot', () async {
    await _seed(db);
    var changes = 0;
    final subscription = source.watchChanges().listen((_) => changes++);
    addTearDown(subscription.cancel);

    await source.snapshot();
    await pumpEventQueue();

    expect(changes, 0);

    await _addCustomer(db, 'علي');
    await pumpEventQueue();

    expect(changes, 1);
  });

  test('restore replaces every table, re-runs the live queries and detaches '
      'the copy', () async {
    await _seed(db);
    final copy = await source.snapshot();
    final rows = await _rows(db);
    for (var i = 0; i < 3; i++) {
      await _addSale(db, 1);
    }
    await db
        .update(db.settings)
        .write(const SettingsCompanion(shopName: Value('محل الجنزوري')));
    final sales = StreamIterator(db.select(db.sales).watch());
    final settings = StreamIterator(db.select(db.settings).watchSingle());
    addTearDown(sales.cancel);
    addTearDown(settings.cancel);
    expect(await sales.moveNext(), isTrue);
    expect(sales.current, hasLength(5));
    expect(await settings.moveNext(), isTrue);
    expect(settings.current.shopName, 'محل الجنزوري');
    var changes = 0;
    final subscription = source.watchChanges().listen((_) => changes++);
    addTearDown(subscription.cancel);

    await source.restore(copy);

    expect(await _rows(db), rows);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    expect(await _schemas(db), ['main']);
    expect(await sales.moveNext(), isTrue);
    expect(sales.current, hasLength(2));
    expect(await settings.moveNext(), isTrue);
    expect(settings.current.shopName, 'زيوت التحرير');
    await pumpEventQueue();
    expect(changes, 1);
  });

  test('a restore keeps each next id above the copy and this phone', () async {
    final customer = await _addCustomer(db, 'حسن');
    for (var i = 0; i < 5; i++) {
      await _addSale(db, customer);
    }
    final phone = AppDatabase(
      NativeDatabase(File('${temp.path}/phone.sqlite')),
    );
    await _seed(phone);
    final gone = await _addCustomer(phone, 'علي');
    await phone.customers.deleteWhere((row) => row.id.equals(gone));
    await phone.expenses.deleteAll();
    final copy = await BackupLocalDataSource(
      db: phone,
      directory: () async => temp,
    ).snapshot();
    await phone.close();

    await source.restore(copy);

    expect(await _sequences(db), {
      'products': 1,
      'customers': 2,
      'sales': 5,
      'sale_lines': 2,
      'payments': 1,
      'payment_allocations': 1,
      'expenses': 1,
    });
    expect(await _addSale(db, 1), 6);
  });

  test('an orphan sale line is refused before the transaction', () async {
    final copy = await brokenCopy(['DELETE FROM sales WHERE id = 2']);

    await expectRefused(copy, isA<InvalidBackupFailure>());
  });

  test('a copy from another schema version is refused', () async {
    final copy = await brokenCopy(['PRAGMA user_version = 2']);

    await expectRefused(copy, isA<IncompatibleBackupFailure>());
  });

  test('a copy breaking a CHECK is refused', () async {
    final copy = await brokenCopy([
      'PRAGMA ignore_check_constraints = ON',
      'UPDATE settings SET default_min_sealed = -1',
    ]);

    await expectRefused(copy, isA<InvalidBackupFailure>());
  });

  test('a copy missing a column is refused', () async {
    final copy = await brokenCopy(['ALTER TABLE customers DROP COLUMN phone']);

    await expectRefused(copy, isA<InvalidBackupFailure>());
  });

  test('a copy missing a table is refused', () async {
    final copy = await brokenCopy(['DROP TABLE expenses']);

    await expectRefused(copy, isA<InvalidBackupFailure>());
  });

  test('a file that is not SQLite is refused before ATTACH', () async {
    await _seed(db);
    final notes = File('${temp.path}/notes.txt')
      ..writeAsStringSync('آخر نسخة: النهارده');

    await expectRefused(notes, isA<InvalidBackupFailure>());
  });

  test('scratchFile names a new file without creating it, and discard '
      'deletes a file and ignores a missing one', () async {
    final scratch = await source.scratchFile();
    final snapshot = await source.snapshot();

    expect(scratch.path, matches(RegExp(r'/oil_restore_\d+\.sqlite$')));
    expect(scratch.parent.path, temp.path);
    expect(scratch.existsSync(), isFalse);

    await source.discard(snapshot);
    await source.discard(scratch);

    expect(snapshot.existsSync(), isFalse);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/features/backup/data/backup_local_data_source_test.dart`
Expected: the file fails to load with `Error: Error when reading
'lib/features/backup/data/backup_local_data_source.dart': No such file or directory`, then `'BackupLocalDataSource'
isn't a type` and `Method not found: 'BackupLocalDataSource'`: `+0 -1: Some tests failed.`

- [ ] **Step 3: The model**

`lib/features/backup/model/backup_copy.dart`:

```dart
import 'package:equatable/equatable.dart';

class BackupCopy extends Equatable {
  final String id;
  final DateTime createdAt;
  final int size;

  const BackupCopy({
    required this.id,
    required this.createdAt,
    required this.size,
  });

  @override
  List<Object?> get props => [id, createdAt, size];
}
```

- [ ] **Step 4: The data source**

`lib/features/backup/data/backup_local_data_source.dart`:

```dart
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/database/app_database.dart';
import '../../../core/error/failures.dart';

class BackupLocalDataSource {
  final AppDatabase db;
  final Future<Directory> Function() directory;

  const BackupLocalDataSource({
    required this.db,
    this.directory = getTemporaryDirectory,
  });

  static const _header = 'SQLite format 3\u0000';

  Stream<void> watchChanges() => db.tableUpdates().map((_) {});

  int get schemaVersion => db.schemaVersion;

  Future<File> snapshot() async {
    final file = await _fresh('oil_snapshot');
    await db.customStatement('VACUUM INTO ?', [file.path]);
    return file;
  }

  Future<File> scratchFile() => _fresh('oil_restore');

  Future<void> restore(File file) async {
    final header = await file
        .openRead(0, _header.length)
        .expand((chunk) => chunk)
        .toList();
    if (String.fromCharCodes(header) != _header) {
      throw const InvalidBackupFailure('The file is not an SQLite database.');
    }
    await db.customStatement('ATTACH DATABASE ? AS backup', [file.path]);
    try {
      await _check();
      await db.transaction(() async {
        await db.customStatement('PRAGMA defer_foreign_keys = ON');
        for (final table in db.allTables) {
          await db.customStatement('DELETE FROM main.${table.actualTableName}');
        }
        for (final table in db.allTables) {
          final name = table.actualTableName;
          await db.customStatement(
            'INSERT INTO main.$name SELECT * FROM backup.$name',
          );
        }
        await db.customStatement(
          'UPDATE main.sqlite_sequence SET seq = max(seq, coalesce('
          '(SELECT b.seq FROM backup.sqlite_sequence b '
          'WHERE b.name = sqlite_sequence.name), 0))',
        );
      });
    } finally {
      await db.customStatement('DETACH DATABASE backup');
    }
    db.markTablesUpdated(db.allTables);
  }

  Future<void> discard(File file) async {
    if (await file.exists()) await file.delete();
  }

  Future<void> _check() async {
    final version = await _pragma('user_version');
    if (version.single.read<int>('user_version') != db.schemaVersion) {
      throw const IncompatibleBackupFailure('The copy has another version.');
    }
    final integrity = await _pragma('quick_check');
    if (integrity.any((row) => row.read<String>('quick_check') != 'ok')) {
      throw const InvalidBackupFailure('The copy is damaged.');
    }
    if ((await _pragma('foreign_key_check')).isNotEmpty) {
      throw const InvalidBackupFailure('The copy has orphan rows.');
    }
    for (final table in db.allTables) {
      final name = table.actualTableName;
      if (await _columns(name, 'backup') != await _columns(name, 'main')) {
        throw const InvalidBackupFailure('The copy has other columns.');
      }
    }
  }

  Future<List<QueryRow>> _pragma(String name) =>
      db.customSelect('PRAGMA backup.$name').get();

  Future<String> _columns(String table, String schema) async {
    final rows = await db
        .customSelect(
          'SELECT name FROM pragma_table_info(?, ?) ORDER BY cid',
          variables: [Variable.withString(table), Variable.withString(schema)],
        )
        .get();
    return rows.map((row) => row.read<String>('name')).join(',');
  }

  Future<File> _fresh(String prefix) async {
    final folder = await directory();
    final stamp = DateTime.now().microsecondsSinceEpoch;
    return File('${folder.path}/${prefix}_$stamp.sqlite');
  }
}
```

- [ ] **Step 5: Run the test to see it pass**

Run: `flutter test test/features/backup/data/backup_local_data_source_test.dart`
Expected: `+11: All tests passed!` (the snapshot, `watchChanges`, the restore, the next ids, the six refusals and
`scratchFile` with `discard`).

- [ ] **Step 6: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1161: All tests passed!` (1150 after Task 3, and these 11). No other test changes: nothing outside this
test reads the new files yet.

- [ ] **Step 7: Format and commit**

```bash
dart format lib/features/backup test/features/backup/data
git add lib/features/backup/model/backup_copy.dart lib/features/backup/data/backup_local_data_source.dart test/features/backup/data/backup_local_data_source_test.dart
git commit -m "Add the backup copy and the local data source" -m "BackupCopy is a copy on Drive: its id, its creation time and its size. BackupLocalDataSource snapshots the database with VACUUM INTO into a new file in the temporary directory while the connection and its streams stay open, names a scratch file for a download, and restores a copy in place: the SQLite header, then ATTACH and user_version, quick_check, foreign_key_check and every table's columns, each refusing before anything changes; one transaction with deferred foreign keys then deletes and copies every table and raises sqlite_sequence to the copy's, so no id this phone issued is issued again; DETACH runs in a finally, then markTablesUpdated re-runs every watching query. watchChanges reports every Drift write. The tests run over a file database in a temp folder and break copies through raw sqlite3." -m "Refs #24" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 5: The remote data source

**Files:**
- Create: `lib/features/backup/data/backup_remote_data_source.dart`, `test/support/backup.dart`
- Test: `test/features/backup/data/backup_remote_data_source_test.dart` (new)

No strings change in Task 5. Nothing registers the class yet: Task 8's `initBackup()` does. This is the app's first
remote data source; `package:googleapis/drive/v3.dart` is imported `as drive` here and in its test (unprefixed, Drive's
`File` hides `dart:io`'s and `file.openRead()` does not compile), and no test reaches a Google or connectivity channel.

**Interfaces:**
- Consumes: `BackupCopy({required this.id, required this.createdAt, required this.size})` (Task 4);
  `AppFormat.fileStamp(DateTime)` (Task 1); `NetworkFailure` and `UnauthorizedFailure` (`core/error/failures.dart`)
  and `InvalidBackupFailure` (Task 3); from Task 1's packages, `GoogleSignIn` (`initialize()`, `authorizationClient`),
  `GoogleSignInAuthorizationClient` (`authorizationForScopes`, `authorizeScopes`, `clearAuthorizationToken(accessToken:)`)
  and `GoogleSignInClientAuthorization` (google_sign_in 7.2.0); `drive.DriveApi` (`driveAppdataScope`, `files.create`,
  `files.list`, `files.delete`, `files.get`), `drive.File`, `drive.Media`, `drive.ResumableUploadOptions`,
  `drive.DownloadOptions.fullMedia` and `drive.DetailedApiRequestError` (googleapis 17.0.0); `Connectivity`
  (`checkConnectivity()`, `onConnectivityChanged`) and `ConnectivityResult` (connectivity_plus 7.3.2); `http.Client`,
  `http.BaseClient` and `MockClient.streaming` (`package:http/testing.dart`, http 1.6.0).
- Produces:
  - `class BackupRemoteDataSource` with `static const scopes = [drive.DriveApi.driveAppdataScope]`,
    `final GoogleSignIn signIn;`, `final Connectivity connectivity;`, `final http.Client Function() httpClient;`,
    `final Duration requestTimeout;`, `BackupRemoteDataSource({required this.signIn, required this.connectivity,
    this.httpClient = http.Client.new, this.requestTimeout = const Duration(minutes: 2)})` (not `const`: it caches
    `initialize()`), `Future<BackupCopy> upload(File file, {required int schemaVersion, required bool interactive})`,
    `Future<List<BackupCopy>> copies({required bool interactive})`, `Future<void> prune({required int keep})`,
    `Future<void> download(BackupCopy copy, File into)` and `Stream<bool> watchOnline()`; the private `_BearerClient`.
  - In `test/support/backup.dart`: `BackupCopy sampleCopy({String id = 'copy-1', DateTime? createdAt, int size =
    4096})`, `createdAt` defaulting to `DateTime(2026, 10, 10, 14, 14)` (local, «2:14 م»);
    `class MockGoogleSignIn extends Mock implements GoogleSignIn {}`, `class MockAuthorizationClient extends Mock
    implements GoogleSignInAuthorizationClient {}`, `class MockConnectivity extends Mock implements Connectivity {}`;
    and `class RecordingClient extends MockClient` with `RecordingClient(Future<http.StreamedResponse> Function(
    http.Request request) answer)`, `final List<http.Request> requests` and `var closes`. Task 6 adds the data source
    and repository mocks to this file, Task 7 `FakeBackupCubit`.

How it behaves (spec "Backup data", D2, D3, D6):
- Every call runs through `_withDrive(call, interactive:)`. `checkConnectivity()` first: a result containing
  `ConnectivityResult.none` (Android reports `[none]`) throws `NetworkFailure` before `initialize()` or any
  authorization (Review Focus 3). Then `_authorize`: `initialize()` once, lazily (`_initialized ??=` caches the
  future, so startup and widget tests never touch the channel), `authorizationForScopes(scopes)` silently, and only
  when `interactive` and the silent call answers null, `authorizeScopes(scopes)` (Play services' picker and consent).
  Still nothing → `UnauthorizedFailure`. Prune and download always pass `interactive: false`.
- `_send` wraps a fresh `httpClient()` in `_BearerClient(token, inner, requestTimeout)`, hands `drive.DriveApi(client)`
  to the call and closes it in a `finally`, which closes the inner client (and on a device aborts a request still
  running). `_BearerClient.send` sets `Authorization: Bearer <token>` on every request, the resumable chunks included,
  and limits each `send` to `requestTimeout`; `googleapis` lets the `TimeoutException` through unwrapped.
- A `drive.DetailedApiRequestError` with status 401 (Play services may hand back a cached token Drive has revoked)
  clears that token through `signIn.authorizationClient.clearAuthorizationToken(accessToken:)`, authorizes again with
  the call's own `interactive` (so a tap after a revoke reaches consent in one tap, and a silent run fails as
  `UnauthorizedFailure` without a prompt) and retries once over a new client; the retry's errors, a second 401
  included, propagate. Any other error rethrows. This `on … rethrow` is the one catch in a data source (flagged in
  the spec); everything else throws for the repository's `guard`.
- `upload` names the copy `oil_<AppFormat.fileStamp(DateTime.now())>.sqlite` (UTC, D3) in `parents: ['appDataFolder']`
  with `appProperties: {'schemaVersion': '<n>'}`. The `drive.Media` is built inside the call, so a 401 retry reopens
  the file. With `drive.ResumableUploadOptions()` the library POSTs the metadata JSON to
  `/resumable/upload/drive/v3/files?uploadType=resumable` with `x-upload-content-type` and `x-upload-content-length`,
  reads the session from the `location` header, then PUTs 1 MB chunks with `content-range`, each but the last
  answered 308 (the library enforces 308, then 200 or 201 for the last), and parses the last answer's file JSON
  (`$fields: 'id,createdTime,size'`). The file exists on Drive only once the last chunk lands, so a failed upload
  leaves nothing (D3).
- `copies` lists `spaces: 'appDataFolder'`, `orderBy: 'createdTime desc'`, `$fields: 'files(id,createdTime,size)'`;
  `_copy` maps each to a `BackupCopy` with `createdTime.toLocal()` and `int.parse(size)` (Drive sends `size` as a
  string). `_list` reads `list.files?.map(_copy).toList() ?? []`: a collection-for over `list.files ?? []` would type
  the element `dynamic` (probed).
- `prune(keep:)` lists and deletes `skip(keep)` in one authorized call, so with five copies it deletes the fourth and
  fifth and with three deletes nothing.
- `download` gets `alt=media` (`drive.DownloadOptions.fullMedia`) as `drive.Media`, streams the body through
  `.timeout(requestTimeout)` (each gap between chunks, so a stalled body cannot hold the Cubit busy, D6) into
  `into.openWrite()`, closes the sink in a `finally`, and throws `InvalidBackupFailure` when the byte count differs
  from `copy.size` (D5 step 1; the header check is Task 4's).
- `watchOnline` maps `onConnectivityChanged` to "no `none` in the list" and applies `distinct`, so `[wifi]` then
  `[wifi, mobile]` is one `true`.

How the tests work:
- `RecordingClient` is a `MockClient.streaming` subclass: each request is copied into a finalized `http.Request` with
  its body bytes, recorded in `requests` and handed to the test's `answer`, which returns a `http.StreamedResponse`,
  so an answer can be a never-completing future or a body that stalls. `close()` only counts. It is a factory so
  the handler it passes to `super.streaming` and its `requests` field share one list. Every test passes
  `httpClient: () => client`, so `closes` counts the clients `_withDrive` made and closed: one per call, two after a
  401 retry, failed or not.
- The `_json`, `_empty`, `_media` and `_refused` helpers build answers; a JSON answer carries
  `application/json` (the library decodes nothing else), a media answer `application/octet-stream` (the library
  refuses a media answer without a `content-type`), and a 401 answer Drive's error body, which the library turns
  into `DetailedApiRequestError(status: 401)`. The library adds `alt=json` to every metadata call and `alt=media` to
  the download, hence those keys in the query assertions.
- `AppFormat.fileStamp` runs `DateFormat`, so `setUpAll` calls `initializeDateFormatting()`. The name is pinned to the
  stamps of `DateTime.now()` read just before and just after the upload (second granularity); that the stamp is UTC
  is Task 1's test.
- The upload test writes a 1.5 MB file (1572864 bytes) into a temp directory: one full 1 MB chunk answered 308 and a
  512 KB last chunk answered with the file JSON; the two PUT bodies together are the file's bytes.
- `requestTimeout` is 200 ms, so the two timeout tests spend real time: a handler returning a `Completer`'s future that
  never completes, and a media body that sends three bytes and stays open.
- mocktail's built-in `const <Never>[]` fallback serves `any()` for `List<String>`, so the scope arguments need no
  `registerFallbackValue`. Queued answers (`tokens.removeAt(0)`) give a first and a second authorization.

- [ ] **Step 1: Write the fixtures** — `test/support/backup.dart`

```dart
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/features/backup/model/backup_copy.dart';

BackupCopy sampleCopy({
  String id = 'copy-1',
  DateTime? createdAt,
  int size = 4096,
}) => BackupCopy(
  id: id,
  createdAt: createdAt ?? DateTime(2026, 10, 10, 14, 14),
  size: size,
);

class MockGoogleSignIn extends Mock implements GoogleSignIn {}

class MockAuthorizationClient extends Mock
    implements GoogleSignInAuthorizationClient {}

class MockConnectivity extends Mock implements Connectivity {}

class RecordingClient extends MockClient {
  final List<http.Request> requests;
  var closes = 0;

  factory RecordingClient(
    Future<http.StreamedResponse> Function(http.Request request) answer,
  ) {
    final requests = <http.Request>[];
    return RecordingClient._(requests, (request, body) async {
      final recorded = http.Request(request.method, request.url)
        ..headers.addAll(request.headers)
        ..bodyBytes = await body.toBytes();
      requests.add(recorded);
      return answer(recorded);
    });
  }

  RecordingClient._(this.requests, super.fn) : super.streaming();

  @override
  void close() => closes++;
}
```

- [ ] **Step 2: Write the failing test** — `test/features/backup/data/backup_remote_data_source_test.dart`

```dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/features/backup/data/backup_remote_data_source.dart';
import 'package:oil/features/backup/model/backup_copy.dart';

import '../../../support/backup.dart';

const _session =
    'https://www.googleapis.com/upload/drive/v3/files?uploadType=resumable&upload_id=session-1';

http.StreamedResponse _json(Object body, {int status = 200}) =>
    http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      status,
      headers: {'content-type': 'application/json; charset=UTF-8'},
    );

http.StreamedResponse _empty(
  int status, {
  Map<String, String> headers = const {},
}) => http.StreamedResponse(const Stream.empty(), status, headers: headers);

http.StreamedResponse _media(Stream<List<int>> bytes) => http.StreamedResponse(
  bytes,
  200,
  headers: {'content-type': 'application/octet-stream'},
);

http.StreamedResponse _refused() => _json({
  'error': {'code': 401, 'message': 'Invalid Credentials'},
}, status: 401);

Map<String, Object> _file(String id, DateTime createdTime, int size) => {
  'id': id,
  'createdTime': createdTime.toIso8601String(),
  'size': '$size',
};

List<String?> _tokens(RecordingClient client) => [
  for (final request in client.requests) request.headers['authorization'],
];

void main() {
  late MockGoogleSignIn signIn;
  late MockAuthorizationClient authorization;
  late MockConnectivity connectivity;
  late Directory directory;

  setUpAll(() => initializeDateFormatting());

  setUp(() {
    signIn = MockGoogleSignIn();
    authorization = MockAuthorizationClient();
    connectivity = MockConnectivity();
    directory = Directory.systemTemp.createTempSync('oil_remote_');
    when(() => signIn.initialize()).thenAnswer((_) async {});
    when(() => signIn.authorizationClient).thenReturn(authorization);
    when(() => authorization.authorizationForScopes(any())).thenAnswer(
      (_) async =>
          const GoogleSignInClientAuthorization(accessToken: 'token-1'),
    );
    when(
      () => authorization.clearAuthorizationToken(
        accessToken: any(named: 'accessToken'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => connectivity.checkConnectivity(),
    ).thenAnswer((_) async => [ConnectivityResult.wifi]);
  });
  tearDown(() => directory.deleteSync(recursive: true));

  BackupRemoteDataSource source(RecordingClient client) =>
      BackupRemoteDataSource(
        signIn: signIn,
        connectivity: connectivity,
        httpClient: () => client,
        requestTimeout: const Duration(milliseconds: 200),
      );

  RecordingClient listing(List<Map<String, Object>> files) =>
      RecordingClient((_) async => _json({'files': files}));

  test('asks only for the hidden app folder', () {
    expect(BackupRemoteDataSource.scopes, [
      'https://www.googleapis.com/auth/drive.appdata',
    ]);
  });

  test('initializes Google sign-in once, on the first call', () async {
    final remote = source(listing([]));

    verifyNever(() => signIn.initialize());

    await remote.copies(interactive: false);
    await remote.copies(interactive: false);

    verify(() => signIn.initialize()).called(1);
  });

  test('no network fails before any authorization or request', () async {
    when(
      () => connectivity.checkConnectivity(),
    ).thenAnswer((_) async => [ConnectivityResult.none]);
    final client = listing([]);

    await expectLater(
      source(client).copies(interactive: true),
      throwsA(isA<NetworkFailure>()),
    );
    verifyNever(() => signIn.initialize());
    verifyNever(() => authorization.authorizationForScopes(any()));
    verifyNever(() => authorization.authorizeScopes(any()));
    expect(client.requests, isEmpty);
  });

  test('a silent call the user must approve fails without a prompt', () async {
    when(
      () => authorization.authorizationForScopes(any()),
    ).thenAnswer((_) async => null);
    final client = listing([]);

    await expectLater(
      source(client).copies(interactive: false),
      throwsA(isA<UnauthorizedFailure>()),
    );
    verifyNever(() => authorization.authorizeScopes(any()));
    expect(client.requests, isEmpty);
  });

  test('a tapped call prompts when the silent one cannot answer', () async {
    when(
      () => authorization.authorizationForScopes(any()),
    ).thenAnswer((_) async => null);
    when(() => authorization.authorizeScopes(any())).thenAnswer(
      (_) async =>
          const GoogleSignInClientAuthorization(accessToken: 'token-2'),
    );
    final client = listing([]);

    expect(await source(client).copies(interactive: true), isEmpty);
    verify(
      () => authorization.authorizeScopes(BackupRemoteDataSource.scopes),
    ).called(1);
    expect(_tokens(client), ['Bearer token-2']);
  });

  test('prune and download never prompt', () async {
    when(
      () => authorization.authorizationForScopes(any()),
    ).thenAnswer((_) async => null);
    final client = listing([]);
    final remote = source(client);

    await expectLater(
      remote.prune(keep: 3),
      throwsA(isA<UnauthorizedFailure>()),
    );
    await expectLater(
      remote.download(sampleCopy(), File('${directory.path}/copy.sqlite')),
      throwsA(isA<UnauthorizedFailure>()),
    );
    verifyNever(() => authorization.authorizeScopes(any()));
    expect(client.requests, isEmpty);
  });

  test(
    'upload starts a resumable session, then sends 1 MB chunks with 308 between',
    () async {
      final bytes = List.generate(1572864, (index) => index % 251);
      final file = File('${directory.path}/snapshot.sqlite')
        ..writeAsBytesSync(bytes);
      final client = RecordingClient(
        (request) async => switch (request.method) {
          'POST' => _empty(200, headers: {'location': _session}),
          _ when request.headers['content-range']!.startsWith('bytes 0-') =>
            _empty(308),
          _ => _json(
            _file('copy-9', DateTime.utc(2026, 10, 10, 9, 14), 1572864),
          ),
        },
      );
      final before = DateTime.now();

      final copy = await source(
        client,
      ).upload(file, schemaVersion: 1, interactive: false);

      final after = DateTime.now();
      expect(
        copy,
        BackupCopy(
          id: 'copy-9',
          createdAt: DateTime.utc(2026, 10, 10, 9, 14).toLocal(),
          size: 1572864,
        ),
      );
      expect(
        [for (final request in client.requests) request.method],
        ['POST', 'PUT', 'PUT'],
      );
      final [start, first, last] = client.requests;
      expect(start.url.path, '/resumable/upload/drive/v3/files');
      expect(start.url.queryParameters, {
        'uploadType': 'resumable',
        'fields': 'id,createdTime,size',
        'alt': 'json',
      });
      expect(start.headers['x-upload-content-type'], 'application/vnd.sqlite3');
      expect(start.headers['x-upload-content-length'], '1572864');
      expect(jsonDecode(start.body), {
        'name': anyOf(
          'oil_${AppFormat.fileStamp(before)}.sqlite',
          'oil_${AppFormat.fileStamp(after)}.sqlite',
        ),
        'parents': ['appDataFolder'],
        'appProperties': {'schemaVersion': '1'},
      });
      expect(
        [first.url, first.headers['content-range']],
        [Uri.parse(_session), 'bytes 0-1048575/1572864'],
      );
      expect(
        [last.url, last.headers['content-range']],
        [Uri.parse(_session), 'bytes 1048576-1572863/1572864'],
      );
      expect([...first.bodyBytes, ...last.bodyBytes], bytes);
      expect(_tokens(client), List.filled(3, 'Bearer token-1'));
      expect(client.closes, 1);
    },
  );

  test('copies lists the app folder newest first, in local time', () async {
    final client = listing([
      _file('copy-2', DateTime.utc(2026, 10, 10, 9, 14), 8192),
      _file('copy-1', DateTime.utc(2026, 10, 9, 21), 4096),
    ]);

    final copies = await source(client).copies(interactive: false);

    expect(copies, [
      BackupCopy(
        id: 'copy-2',
        createdAt: DateTime.utc(2026, 10, 10, 9, 14).toLocal(),
        size: 8192,
      ),
      BackupCopy(
        id: 'copy-1',
        createdAt: DateTime.utc(2026, 10, 9, 21).toLocal(),
        size: 4096,
      ),
    ]);
    expect(copies.first.createdAt.isUtc, isFalse);
    final request = client.requests.single;
    expect(request.method, 'GET');
    expect(request.url.path, '/drive/v3/files');
    expect(request.url.queryParameters, {
      'spaces': 'appDataFolder',
      'orderBy': 'createdTime desc',
      'fields': 'files(id,createdTime,size)',
      'alt': 'json',
    });
    expect(_tokens(client), ['Bearer token-1']);
    expect(client.closes, 1);
  });

  test('prune keeps the newest three and deletes the rest', () async {
    final files = [
      for (var index = 1; index <= 5; index++)
        _file('copy-$index', DateTime.utc(2026, 10, 11 - index), 4096),
    ];
    final client = RecordingClient(
      (request) async =>
          request.method == 'GET' ? _json({'files': files}) : _empty(204),
    );

    await source(client).prune(keep: 3);

    expect(
      [
        for (final request in client.requests)
          '${request.method} ${request.url.path}',
      ],
      [
        'GET /drive/v3/files',
        'DELETE /drive/v3/files/copy-4',
        'DELETE /drive/v3/files/copy-5',
      ],
    );
    expect(_tokens(client), List.filled(3, 'Bearer token-1'));
    expect(client.closes, 1);
  });

  test('prune deletes nothing with three copies', () async {
    final client = listing([
      for (var index = 1; index <= 3; index++)
        _file('copy-$index', DateTime.utc(2026, 10, 11 - index), 4096),
    ]);

    await source(client).prune(keep: 3);

    expect(client.requests.single.method, 'GET');
  });

  test('download writes the copy\'s bytes into the file', () async {
    final bytes = List.generate(4096, (index) => index % 256);
    final client = RecordingClient((_) async => _media(Stream.value(bytes)));
    final into = File('${directory.path}/copy.sqlite');

    await source(client).download(sampleCopy(id: 'copy-3'), into);

    expect(into.readAsBytesSync(), bytes);
    final request = client.requests.single;
    expect(request.url.path, '/drive/v3/files/copy-3');
    expect(request.url.queryParameters, {'alt': 'media'});
    expect(_tokens(client), ['Bearer token-1']);
    expect(client.closes, 1);
  });

  test('a download shorter than the copy is not a valid copy', () async {
    final client = RecordingClient(
      (_) async => _media(Stream.value(List.filled(4000, 1))),
    );

    await expectLater(
      source(
        client,
      ).download(sampleCopy(), File('${directory.path}/copy.sqlite')),
      throwsA(isA<InvalidBackupFailure>()),
    );
    expect(client.closes, 1);
  });

  test('a request that never answers times out', () async {
    final client = RecordingClient(
      (_) => Completer<http.StreamedResponse>().future,
    );

    await expectLater(
      source(client).copies(interactive: false),
      throwsA(isA<TimeoutException>()),
    );
    expect(client.closes, 1);
  });

  test('a download that stalls mid-file times out', () async {
    final body = StreamController<List<int>>()..add([1, 2, 3]);
    final client = RecordingClient((_) async => _media(body.stream));

    await expectLater(
      source(
        client,
      ).download(sampleCopy(), File('${directory.path}/copy.sqlite')),
      throwsA(isA<TimeoutException>()),
    );
    expect(client.closes, 1);
  });

  test('a refused token is cleared and the call retried once', () async {
    final tokens = ['token-1', 'token-2'];
    when(() => authorization.authorizationForScopes(any())).thenAnswer(
      (_) async =>
          GoogleSignInClientAuthorization(accessToken: tokens.removeAt(0)),
    );
    final client = RecordingClient(
      (request) async => request.headers['authorization'] == 'Bearer token-1'
          ? _refused()
          : _json({'files': []}),
    );

    expect(await source(client).copies(interactive: false), isEmpty);
    verify(
      () => authorization.clearAuthorizationToken(accessToken: 'token-1'),
    ).called(1);
    expect(_tokens(client), ['Bearer token-1', 'Bearer token-2']);
    expect(client.closes, 2);
  });

  test('after a refusal a tapped call may prompt again', () async {
    final silent = [
      const GoogleSignInClientAuthorization(accessToken: 'token-1'),
      null,
    ];
    when(
      () => authorization.authorizationForScopes(any()),
    ).thenAnswer((_) async => silent.removeAt(0));
    when(() => authorization.authorizeScopes(any())).thenAnswer(
      (_) async =>
          const GoogleSignInClientAuthorization(accessToken: 'token-2'),
    );
    final client = RecordingClient(
      (request) async => request.headers['authorization'] == 'Bearer token-1'
          ? _refused()
          : _json({'files': []}),
    );

    expect(await source(client).copies(interactive: true), isEmpty);
    verify(
      () => authorization.authorizeScopes(BackupRemoteDataSource.scopes),
    ).called(1);
    expect(_tokens(client), ['Bearer token-1', 'Bearer token-2']);
  });

  test('after a refusal a silent call fails without a prompt', () async {
    final silent = [
      const GoogleSignInClientAuthorization(accessToken: 'token-1'),
      null,
    ];
    when(
      () => authorization.authorizationForScopes(any()),
    ).thenAnswer((_) async => silent.removeAt(0));
    final client = RecordingClient((_) async => _refused());

    await expectLater(
      source(client).copies(interactive: false),
      throwsA(isA<UnauthorizedFailure>()),
    );
    verifyNever(() => authorization.authorizeScopes(any()));
    expect(client.requests, hasLength(1));
    expect(client.closes, 1);
  });

  test('a second refusal is thrown', () async {
    final client = RecordingClient((_) async => _refused());

    await expectLater(
      source(client).copies(interactive: false),
      throwsA(
        isA<drive.DetailedApiRequestError>().having(
          (error) => error.status,
          'status',
          401,
        ),
      ),
    );
    verify(
      () => authorization.clearAuthorizationToken(accessToken: 'token-1'),
    ).called(1);
    expect(client.requests, hasLength(2));
    expect(client.closes, 2);
  });

  test('any other Drive error is thrown without a retry', () async {
    final client = RecordingClient(
      (_) async => _json({
        'error': {'code': 500, 'message': 'Backend Error'},
      }, status: 500),
    );

    await expectLater(
      source(client).copies(interactive: false),
      throwsA(
        isA<drive.DetailedApiRequestError>().having(
          (error) => error.status,
          'status',
          500,
        ),
      ),
    );
    verifyNever(
      () => authorization.clearAuthorizationToken(
        accessToken: any(named: 'accessToken'),
      ),
    );
    expect(client.requests, hasLength(1));
    expect(client.closes, 1);
  });

  test('watchOnline says whether a network is up, once per change', () {
    final changes = StreamController<List<ConnectivityResult>>();
    when(
      () => connectivity.onConnectivityChanged,
    ).thenAnswer((_) => changes.stream);

    expect(
      source(listing([])).watchOnline(),
      emitsInOrder([true, false, true, emitsDone]),
    );
    changes
      ..add([ConnectivityResult.wifi])
      ..add([ConnectivityResult.wifi, ConnectivityResult.mobile])
      ..add([ConnectivityResult.none])
      ..add([ConnectivityResult.none])
      ..add([ConnectivityResult.mobile])
      ..close();
  });
}
```

- [ ] **Step 3: Run it to see it fail**

Run: `flutter test test/features/backup/data/backup_remote_data_source_test.dart`
Expected: the file fails to load with `Error: Error when reading
'lib/features/backup/data/backup_remote_data_source.dart': No such file or directory`, then `'BackupRemoteDataSource'
isn't a type.`, `Method not found: 'BackupRemoteDataSource'.` and `Undefined name 'BackupRemoteDataSource'.`:
`+0 -1: Some tests failed.`

- [ ] **Step 4: The remote data source** — `lib/features/backup/data/backup_remote_data_source.dart`

```dart
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

import '../../../core/error/failures.dart';
import '../../../core/utils/app_format.dart';
import '../model/backup_copy.dart';

class BackupRemoteDataSource {
  static const scopes = [drive.DriveApi.driveAppdataScope];

  final GoogleSignIn signIn;
  final Connectivity connectivity;
  final http.Client Function() httpClient;
  final Duration requestTimeout;
  Future<void>? _initialized;

  BackupRemoteDataSource({
    required this.signIn,
    required this.connectivity,
    this.httpClient = http.Client.new,
    this.requestTimeout = const Duration(minutes: 2),
  });

  Future<BackupCopy> upload(
    File file, {
    required int schemaVersion,
    required bool interactive,
  }) => _withDrive(
    (api) async => _copy(
      await api.files.create(
        drive.File(
          name: 'oil_${AppFormat.fileStamp(DateTime.now())}.sqlite',
          parents: ['appDataFolder'],
          appProperties: {'schemaVersion': '$schemaVersion'},
        ),
        uploadMedia: drive.Media(
          file.openRead(),
          await file.length(),
          contentType: 'application/vnd.sqlite3',
        ),
        uploadOptions: drive.ResumableUploadOptions(),
        $fields: 'id,createdTime,size',
      ),
    ),
    interactive: interactive,
  );

  Future<List<BackupCopy>> copies({required bool interactive}) =>
      _withDrive(_list, interactive: interactive);

  Future<void> prune({required int keep}) => _withDrive((api) async {
    for (final copy in (await _list(api)).skip(keep)) {
      await api.files.delete(copy.id);
    }
  }, interactive: false);

  Future<void> download(BackupCopy copy, File into) => _withDrive((api) async {
    final media =
        await api.files.get(
              copy.id,
              downloadOptions: drive.DownloadOptions.fullMedia,
            )
            as drive.Media;
    final sink = into.openWrite();
    var length = 0;
    try {
      await for (final bytes in media.stream.timeout(requestTimeout)) {
        length += bytes.length;
        sink.add(bytes);
      }
    } finally {
      await sink.close();
    }
    if (length != copy.size) {
      throw const InvalidBackupFailure('The download is not the copy\'s size.');
    }
  }, interactive: false);

  Stream<bool> watchOnline() => connectivity.onConnectivityChanged
      .map((results) => !results.contains(ConnectivityResult.none))
      .distinct();

  Future<T> _withDrive<T>(
    Future<T> Function(drive.DriveApi api) call, {
    required bool interactive,
  }) async {
    final network = await connectivity.checkConnectivity();
    if (network.contains(ConnectivityResult.none)) {
      throw const NetworkFailure('No internet connection.');
    }
    final authorization = await _authorize(interactive: interactive);
    try {
      return await _send(call, authorization.accessToken);
    } on drive.DetailedApiRequestError catch (error) {
      if (error.status != 401) rethrow;
      await signIn.authorizationClient.clearAuthorizationToken(
        accessToken: authorization.accessToken,
      );
      final renewed = await _authorize(interactive: interactive);
      return _send(call, renewed.accessToken);
    }
  }

  Future<T> _send<T>(
    Future<T> Function(drive.DriveApi api) call,
    String token,
  ) async {
    final client = _BearerClient(token, httpClient(), requestTimeout);
    try {
      return await call(drive.DriveApi(client));
    } finally {
      client.close();
    }
  }

  Future<GoogleSignInClientAuthorization> _authorize({
    required bool interactive,
  }) async {
    await (_initialized ??= signIn.initialize());
    final client = signIn.authorizationClient;
    final authorization =
        await client.authorizationForScopes(scopes) ??
        (interactive ? await client.authorizeScopes(scopes) : null);
    return authorization ??
        (throw const UnauthorizedFailure('Drive is not authorized.'));
  }

  Future<List<BackupCopy>> _list(drive.DriveApi api) async {
    final list = await api.files.list(
      spaces: 'appDataFolder',
      orderBy: 'createdTime desc',
      $fields: 'files(id,createdTime,size)',
    );
    return list.files?.map(_copy).toList() ?? [];
  }

  BackupCopy _copy(drive.File file) => BackupCopy(
    id: file.id!,
    createdAt: file.createdTime!.toLocal(),
    size: int.parse(file.size!),
  );
}

class _BearerClient extends http.BaseClient {
  final String token;
  final http.Client inner;
  final Duration timeout;

  _BearerClient(this.token, this.inner, this.timeout);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers['Authorization'] = 'Bearer $token';
    return inner.send(request).timeout(timeout);
  }

  @override
  void close() => inner.close();
}
```

- [ ] **Step 5: Run the test to see it pass**

Run: `flutter test test/features/backup/data/backup_remote_data_source_test.dart`
Expected: `+20: All tests passed!`

- [ ] **Step 6: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1181: All tests passed!` (1161 after Task 4, and these 20).

- [ ] **Step 7: Format and commit**

```bash
dart format lib/features/backup/data/backup_remote_data_source.dart test/support/backup.dart test/features/backup/data/backup_remote_data_source_test.dart
git add lib/features/backup/data/backup_remote_data_source.dart test/support/backup.dart test/features/backup/data/backup_remote_data_source_test.dart
git commit -m "Add the Drive remote data source" -m "BackupRemoteDataSource reaches Drive's hidden app folder through googleapis over a private bearer client. Each call checks connectivity first, so [none] is a NetworkFailure before any authorization; authorizes drive.appdata silently and prompts only on a tap; sends every request with the token under requestTimeout; closes the inner client when done; and on a 401 clears the token, authorizes again with the call's interactive and retries once. upload is resumable (1 MB chunks; the copy exists only once the last lands), copies lists newest first in local time, prune deletes all but the newest keep, download checks the bytes against Drive's size under the same timeout, and watchOnline maps connectivity to a distinct bool. test/support/backup.dart gives sampleCopy, the Google and connectivity mocks and RecordingClient, a MockClient that records requests and close()." -m "Refs #24" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 6: The repository

**Files:**
- Create: `lib/features/backup/data/backup_repository.dart`
- Modify: `test/support/backup.dart`
- Test: `test/features/backup/data/backup_repository_test.dart` (new)

No strings change in Task 6. Nothing registers the class yet: Task 8's `initBackup()` does.

**Interfaces:**
- Consumes: `BackupCopy` and `BackupLocalDataSource` (`watchChanges()`, `schemaVersion`, `snapshot()`,
  `scratchFile()`, `restore(File)`, `discard(File)`) (Task 4); `BackupRemoteDataSource` (`upload`, `copies`, `prune`,
  `download`, `watchOnline`) and `sampleCopy` (Task 5); `guard` and `guardStream` (`lib/core/utils/guard.dart`);
  `Failure.fromException` passing a thrown `Failure` through and mapping `SocketException` to `NetworkFailure`
  (Task 3); `DatabaseFailure`, `NetworkFailure`, `TimeoutFailure`, `UnauthorizedFailure`, `InvalidBackupFailure` and
  `IncompatibleBackupFailure`.
- Produces:
  - `class BackupRepository` with `static const keptCopies = 3`, `final BackupLocalDataSource local;`,
    `final BackupRemoteDataSource remote;`, `const BackupRepository({required this.local, required this.remote})`,
    `Stream<Either<Failure, Unit>> watchChanges()`, `Stream<Either<Failure, bool>> watchOnline()`,
    `Future<Either<Failure, BackupCopy>> backUp({required bool interactive})`,
    `Future<Either<Failure, List<BackupCopy>>> copies()`, `Future<Either<Failure, BackupCopy?>> latest()` and
    `Future<Either<Failure, Unit>> restore(BackupCopy copy)`.
  - In `test/support/backup.dart`: `class MockBackupLocalDataSource extends Mock implements BackupLocalDataSource {}`,
    `class MockBackupRemoteDataSource extends Mock implements BackupRemoteDataSource {}` and
    `class MockBackupRepository extends Mock implements BackupRepository {}`. Task 7's Cubit test uses the last.

How it behaves (spec "Backup data", D3, D5):
- Every method is one `guard` (streams one `guardStream`), as `architecture.md` asks; the `try`/`finally` blocks
  inside only clean up, they catch nothing.
- `backUp` snapshots (`VACUUM INTO`, Task 4), uploads with `local.schemaVersion` and the caller's `interactive`, then
  prunes to `keptCopies` inside its own `guard`, whose `Left` is ignored: a failed prune is still a success, and the
  next backup prunes again (Review Focus 5). An upload that throws skips the prune, so a failed upload never deletes
  a copy. The snapshot is discarded in a `finally`, on success and failure; a snapshot that fails leaves nothing to
  discard.
- `copies()` is the tap's list (interactive: «استرجاع نسخة» and the first-backup question); `latest()` is the silent
  read behind D6's Truth, the newest copy or null.
- `restore` takes a fresh scratch path, downloads the copy into it (the size check is Task 5's), restores it (the
  header, `ATTACH` and validation are Task 4's) and discards it in a `finally`, on success and failure.
- `watchChanges` maps each Drift change to `unit`; both streams turn errors into `Left`s and keep going.

How the tests work:
- Both data sources are mocktail mocks; `File('')` and `sampleCopy()` are registered as fallbacks for `any()`. The
  files never exist: the local source is mocked, so `_snapshot` and `_scratch` are only identities.
- The `Left` tests throw a `Failure` from a mock and read it back through `Failure.fromException`'s passthrough, so
  the failure the data source chose (a `NetworkFailure` from `[none]`, an `InvalidBackupFailure` from a short
  download) reaches the Cubit unchanged. A `SqliteException` reads `DatabaseFailure` and a `SocketException`
  `NetworkFailure`.
- `verifyInOrder` pins snapshot → upload → prune → discard and scratch → download → restore → discard.

- [ ] **Step 1: Add the data source and repository mocks to `test/support/backup.dart`**

Replace:

```dart
import 'package:mocktail/mocktail.dart';
import 'package:oil/features/backup/model/backup_copy.dart';

BackupCopy sampleCopy({
  String id = 'copy-1',
  DateTime? createdAt,
  int size = 4096,
}) => BackupCopy(
  id: id,
  createdAt: createdAt ?? DateTime(2026, 10, 10, 14, 14),
  size: size,
);

class MockGoogleSignIn extends Mock implements GoogleSignIn {}
```

With:

```dart
import 'package:mocktail/mocktail.dart';
import 'package:oil/features/backup/data/backup_local_data_source.dart';
import 'package:oil/features/backup/data/backup_remote_data_source.dart';
import 'package:oil/features/backup/data/backup_repository.dart';
import 'package:oil/features/backup/model/backup_copy.dart';

BackupCopy sampleCopy({
  String id = 'copy-1',
  DateTime? createdAt,
  int size = 4096,
}) => BackupCopy(
  id: id,
  createdAt: createdAt ?? DateTime(2026, 10, 10, 14, 14),
  size: size,
);

class MockBackupLocalDataSource extends Mock implements BackupLocalDataSource {}

class MockBackupRemoteDataSource extends Mock
    implements BackupRemoteDataSource {}

class MockBackupRepository extends Mock implements BackupRepository {}

class MockGoogleSignIn extends Mock implements GoogleSignIn {}
```

- [ ] **Step 2: Write the failing test** — `test/features/backup/data/backup_repository_test.dart`

```dart
import 'dart:async';
import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/backup/data/backup_repository.dart';
import 'package:oil/features/backup/model/backup_copy.dart';
import 'package:sqlite3/common.dart' show SqliteException;

import '../../../support/backup.dart';

final _snapshot = File('oil_snapshot_1.sqlite');
final _scratch = File('oil_restore_1.sqlite');
final _copy = sampleCopy();

final _sqlite = SqliteException(
  extendedResultCode: 13,
  message: 'database or disk is full',
);

Matcher _failed<T>(Matcher matcher) => isA<Left<Failure, T>>().having(
  (left) => left.fold((failure) => failure, (_) => null),
  'failure',
  matcher,
);

void main() {
  late MockBackupLocalDataSource local;
  late MockBackupRemoteDataSource remote;
  late BackupRepository repository;

  setUpAll(() {
    registerFallbackValue(File(''));
    registerFallbackValue(sampleCopy());
  });

  setUp(() {
    local = MockBackupLocalDataSource();
    remote = MockBackupRemoteDataSource();
    repository = BackupRepository(local: local, remote: remote);
    when(() => local.schemaVersion).thenReturn(1);
    when(() => local.snapshot()).thenAnswer((_) async => _snapshot);
    when(() => local.scratchFile()).thenAnswer((_) async => _scratch);
    when(() => local.discard(any())).thenAnswer((_) async {});
    when(() => remote.prune(keep: any(named: 'keep'))).thenAnswer((_) async {});
  });

  test('keeps three copies', () {
    expect(BackupRepository.keptCopies, 3);
  });

  test('watchChanges passes each change as unit and errors as Lefts', () {
    final changes = StreamController<void>();
    when(() => local.watchChanges()).thenAnswer((_) => changes.stream);
    final guarded = repository.watchChanges();
    changes
      ..add(null)
      ..addError(_sqlite)
      ..close();

    expect(
      guarded,
      emitsInOrder([
        const Right<Failure, Unit>(unit),
        _failed<Unit>(isA<DatabaseFailure>()),
        emitsDone,
      ]),
    );
  });

  test('watchOnline passes the network state and errors as Lefts', () {
    final online = StreamController<bool>();
    when(() => remote.watchOnline()).thenAnswer((_) => online.stream);
    final guarded = repository.watchOnline();
    online
      ..add(false)
      ..add(true)
      ..addError(const SocketException('Network is unreachable'))
      ..close();

    expect(
      guarded,
      emitsInOrder([
        const Right<Failure, bool>(false),
        const Right<Failure, bool>(true),
        _failed<bool>(isA<NetworkFailure>()),
        emitsDone,
      ]),
    );
  });

  test(
    'backUp uploads a snapshot, prunes to three and deletes the snapshot',
    () async {
      when(
        () => remote.upload(_snapshot, schemaVersion: 1, interactive: true),
      ).thenAnswer((_) async => _copy);

      expect(
        await repository.backUp(interactive: true),
        Right<Failure, BackupCopy>(_copy),
      );
      verifyInOrder([
        () => local.snapshot(),
        () => remote.upload(_snapshot, schemaVersion: 1, interactive: true),
        () => remote.prune(keep: 3),
        () => local.discard(_snapshot),
      ]);
    },
  );

  test('a failed upload never prunes and still deletes the snapshot', () async {
    when(
      () => remote.upload(_snapshot, schemaVersion: 1, interactive: false),
    ).thenThrow(const NetworkFailure('No internet connection.'));

    expect(
      await repository.backUp(interactive: false),
      _failed<BackupCopy>(isA<NetworkFailure>()),
    );
    verifyNever(() => remote.prune(keep: any(named: 'keep')));
    verify(() => local.discard(_snapshot)).called(1);
  });

  test('a failed prune still backs up', () async {
    when(
      () => remote.upload(_snapshot, schemaVersion: 1, interactive: false),
    ).thenAnswer((_) async => _copy);
    when(
      () => remote.prune(keep: 3),
    ).thenThrow(const TimeoutFailure('Drive timed out.'));

    expect(
      await repository.backUp(interactive: false),
      Right<Failure, BackupCopy>(_copy),
    );
    verify(() => local.discard(_snapshot)).called(1);
  });

  test('a failed snapshot uploads nothing', () async {
    when(() => local.snapshot()).thenThrow(_sqlite);

    expect(
      await repository.backUp(interactive: true),
      _failed<BackupCopy>(isA<DatabaseFailure>()),
    );
    verifyNever(
      () => remote.upload(
        any(),
        schemaVersion: any(named: 'schemaVersion'),
        interactive: any(named: 'interactive'),
      ),
    );
    verifyNever(() => local.discard(any()));
  });

  test(
    'copies asks interactively and latest silently, for the newest',
    () async {
      final copies = [sampleCopy(id: 'copy-2'), sampleCopy(id: 'copy-1')];
      when(
        () => remote.copies(interactive: any(named: 'interactive')),
      ).thenAnswer((_) async => copies);

      expect(
        await repository.copies(),
        Right<Failure, List<BackupCopy>>(copies),
      );
      verify(() => remote.copies(interactive: true)).called(1);

      expect(
        await repository.latest(),
        Right<Failure, BackupCopy?>(copies.first),
      );
      verify(() => remote.copies(interactive: false)).called(1);
    },
  );

  test('latest is null with no copies, and copies fail as Lefts', () async {
    when(() => remote.copies(interactive: false)).thenAnswer((_) async => []);

    expect(await repository.latest(), const Right<Failure, BackupCopy?>(null));

    when(
      () => remote.copies(interactive: false),
    ).thenThrow(const UnauthorizedFailure('Drive is not authorized.'));
    when(
      () => remote.copies(interactive: true),
    ).thenThrow(const NetworkFailure('No internet connection.'));

    expect(
      await repository.latest(),
      _failed<BackupCopy?>(isA<UnauthorizedFailure>()),
    );
    expect(
      await repository.copies(),
      _failed<List<BackupCopy>>(isA<NetworkFailure>()),
    );
  });

  test(
    'restore downloads the copy into a scratch file, restores it and deletes it',
    () async {
      when(() => remote.download(_copy, _scratch)).thenAnswer((_) async {});
      when(() => local.restore(_scratch)).thenAnswer((_) async {});

      expect(await repository.restore(_copy), const Right<Failure, Unit>(unit));
      verifyInOrder([
        () => local.scratchFile(),
        () => remote.download(_copy, _scratch),
        () => local.restore(_scratch),
        () => local.discard(_scratch),
      ]);
    },
  );

  test(
    'a failed download restores nothing and deletes the scratch file',
    () async {
      when(() => remote.download(_copy, _scratch)).thenThrow(
        const InvalidBackupFailure('The download is not the copy\'s size.'),
      );

      expect(
        await repository.restore(_copy),
        _failed<Unit>(isA<InvalidBackupFailure>()),
      );
      verifyNever(() => local.restore(any()));
      verify(() => local.discard(_scratch)).called(1);
    },
  );

  test('a refused copy is a Left and the scratch file is deleted', () async {
    when(() => remote.download(_copy, _scratch)).thenAnswer((_) async {});
    when(() => local.restore(_scratch)).thenThrow(
      const IncompatibleBackupFailure('The copy is another schema version.'),
    );

    expect(
      await repository.restore(_copy),
      _failed<Unit>(isA<IncompatibleBackupFailure>()),
    );
    verify(() => local.discard(_scratch)).called(1);
  });
}
```

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/features/backup/data/backup_remote_data_source_test.dart test/features/backup/data/backup_repository_test.dart`
Expected: both files fail to load with `test/support/backup.dart:8:8: Error: Error when reading
'lib/features/backup/data/backup_repository.dart': No such file or directory` and `Type 'BackupRepository' not found.`
(the support file's new import breaks Task 5's test too, whose load also reports `The Dart compiler exited
unexpectedly.`), and the repository test names the same file for its own import: `+0 -2: Some tests failed.`

- [ ] **Step 4: The repository** — `lib/features/backup/data/backup_repository.dart`

```dart
import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/guard.dart';
import '../model/backup_copy.dart';
import 'backup_local_data_source.dart';
import 'backup_remote_data_source.dart';

class BackupRepository {
  static const keptCopies = 3;

  final BackupLocalDataSource local;
  final BackupRemoteDataSource remote;

  const BackupRepository({required this.local, required this.remote});

  Stream<Either<Failure, Unit>> watchChanges() =>
      guardStream(() => local.watchChanges().map((_) => unit));

  Stream<Either<Failure, bool>> watchOnline() =>
      guardStream(remote.watchOnline);

  Future<Either<Failure, BackupCopy>> backUp({required bool interactive}) =>
      guard(() async {
        final file = await local.snapshot();
        try {
          final copy = await remote.upload(
            file,
            schemaVersion: local.schemaVersion,
            interactive: interactive,
          );
          await guard(() => remote.prune(keep: keptCopies));
          return copy;
        } finally {
          await local.discard(file);
        }
      });

  Future<Either<Failure, List<BackupCopy>>> copies() =>
      guard(() => remote.copies(interactive: true));

  Future<Either<Failure, BackupCopy?>> latest() =>
      guard(() async => (await remote.copies(interactive: false)).firstOrNull);

  Future<Either<Failure, Unit>> restore(BackupCopy copy) => guard(() async {
    final file = await local.scratchFile();
    try {
      await remote.download(copy, file);
      await local.restore(file);
      return unit;
    } finally {
      await local.discard(file);
    }
  });
}
```

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/backup/data/backup_remote_data_source_test.dart test/features/backup/data/backup_repository_test.dart`
Expected: `+32: All tests passed!` (Task 5's 20 and these 12).

- [ ] **Step 6: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1193: All tests passed!` (1181 after Task 5, and these 12).

- [ ] **Step 7: Format and commit**

```bash
dart format lib/features/backup/data/backup_repository.dart test/support/backup.dart test/features/backup/data/backup_repository_test.dart
git add lib/features/backup/data/backup_repository.dart test/support/backup.dart test/features/backup/data/backup_repository_test.dart
git commit -m "Add the backup repository" -m "BackupRepository guards both data sources. backUp snapshots the database, uploads it, prunes Drive to keptCopies (3) inside its own guard, so a failed prune is still a success, and deletes the snapshot either way; a failed upload never prunes. copies lists interactively for a tap and latest reads the newest copy silently. restore downloads the copy into a scratch file, restores it in place and deletes the file either way. watchChanges and watchOnline go through guardStream. test/support/backup.dart gains MockBackupLocalDataSource, MockBackupRemoteDataSource and MockBackupRepository." -m "Refs #24" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 7: `BackupState` and `BackupCubit`

**Files:**
- Create: `lib/features/backup/view_model/backup_state.dart`, `lib/features/backup/view_model/backup_cubit.dart`
- Modify: `test/support/backup.dart` (adds `FakeBackupCubit`)
- Test: `test/features/backup/view_model/backup_cubit_test.dart` (new)

No strings change in Task 7, and the ARB files are not touched: a Cubit renders no text. Its test reads Task 2's
`backupNote` to pin «3» to `keptCopies`. Nothing registers the Cubit yet: Task 8 adds `initBackup()`.

**Interfaces:**
- Consumes: `BackupCopy` (`id`, `createdAt`, `size`) (Task 4); `BackupRepository` (`watchChanges()`,
  `watchOnline()`, `backUp(interactive:)`, `copies()`, `latest()`, `restore(copy)`, `keptCopies`) (Task 6);
  `CancelledFailure` and `InvalidBackupFailure` (Task 3), `NetworkFailure`, `TimeoutFailure`, `UnauthorizedFailure`
  and `ServerFailure`; `l10n.backupNote` (Task 2); in `test/support/backup.dart`, `sampleCopy({id, createdAt, size})`
  (Task 5) and `MockBackupRepository` (Task 6); `installHydratedStorageStub` and `InMemoryStorage`
  (`test/support/hydrated_storage_stub.dart`).
- Produces:
  - `enum BackupHealth { ok, offline, failed }` and `enum BackupStatus { idle, checking, backingUp, autoBackingUp,
    listing, found, choosing, restoring, backedUp, restored, failed }`, in that order.
  - `final class BackupState extends Equatable` with `final DateTime today;`, `final DateTime? lastBackupAt;`,
    `final bool linked;`, `final bool pending;`, `final BackupHealth health;`, `final BackupStatus status;`,
    `final Failure? failure;`, `final List<BackupCopy> copies;`, `const BackupState({required this.today,
    this.lastBackupAt, this.linked = false, this.pending = false, this.health = BackupHealth.ok, this.status =
    BackupStatus.idle, this.failure, this.copies = const []})`, all eight in `props`; `bool get isBusy` (`checking`
    through `restoring`); `BackupState copyWith({DateTime? today, DateTime? lastBackupAt, bool? linked, bool? pending,
    BackupHealth? health, BackupStatus? status, Failure? failure, List<BackupCopy>? copies})`.
  - `class BackupCubit extends HydratedCubit<BackupState>` with `final BackupRepository repository;`,
    `final DateTime Function() now;`, `BackupCubit({required this.repository, this.now = DateTime.now})` (first state
    `BackupState(today: <now()'s midnight>)` unless storage holds one), `storagePrefix` `'BackupCubit'`,
    `void start()`, `void appResumed()`, `void appPaused()`, `Future<void> backUp()`, `Future<void> backUpOver()`,
    `void restoreInstead()`, `Future<void> chooseCopy()`, `Future<void> restore(BackupCopy copy)`,
    `void cancelRestore()`, `BackupState? fromJson(Map<String, dynamic> json)` and
    `Map<String, dynamic>? toJson(BackupState state)`.
  - In `test/support/backup.dart`: `class FakeBackupCubit extends Cubit<BackupState> implements BackupCubit` with
    `FakeBackupCubit(super.initialState)`; `final calls = <String>[]`, to which every intent adds its method name
    (`'start'`, `'appResumed'`, `'appPaused'`, `'backUp'`, `'backUpOver'`, `'restoreInstead'`, `'chooseCopy'`,
    `'restore'`, `'cancelRestore'`) and emits nothing; `final restored = <BackupCopy>[]`, to which `restore(copy)` also
    adds the copy; `repository` and `now` throwing `UnimplementedError`; `void push(BackupState state)`, which emits;
    and a `noSuchMethod` override that leaves the hydrated members (`hydrate`, `fromJson`, `toJson`, `storagePrefix`,
    `storageToken`, `id`, `clear`) to `Object`'s. Without the override the class does not compile
    (`non_abstract_class_inherits_abstract_member`). Tasks 8, 10 and 12 use the fake.

How it behaves (spec D6, D7, "ViewModel"):
- Hydration persists `lastBackupAt`, `linked` and `pending`. `lastBackupAt` is stored as UTC ISO 8601 and read back
  `.toLocal()`, so Egypt's DST change cannot shift it. `today`, `health`, `status`, `failure` and `copies` always start
  fresh: `today` from `now()`, `health` ok, `idle`. A bad shape (a `lastBackupAt` that is neither a string nor null, a
  `linked` or `pending` that is not a bool, a missing key) makes `fromJson` return null, as `LocaleCubit`'s does, so
  the Cubit starts unlinked with nothing pending. An unparsable date string drops only `lastBackupAt`: a linked
  install's `start()` reads it again from Drive.
- `start()` subscribes to `watchChanges()`, swapping the subscription as `SettingsCubit.watch()` does. Every event
  counts one change; the first marks `pending`, later ones emit nothing. The check matters: `emit` skips an equal state only
  after a first emit, and a hydrated Cubit's first emit always goes through. Then a linked install backs up silently if
  `pending`, else reads `latest()`. An unlinked one does nothing more, so a fresh install, and every widget and app
  test, never reaches Google or connectivity.
- `copyWith` keeps every field it is not given, except that passing a `status` also replaces `failure` and `copies`
  (null and empty unless given). Marking `pending` or moving `today` therefore keeps a running status with its failure
  and copies.
- `_upload` reads the change count, then emits `linked: true` with `backingUp` (tapped) or `autoBackingUp`
  (automatic). Every upload links: a tap on a linked install, the first tap that found no copies, `backUpOver()`, and
  automatic runs, which only a linked install reaches. On success `lastBackupAt` is the copy's `createdAt`, `health` is
  ok, `pending` stays true only if the count moved (a write during the upload, Review Focus 4), the online subscription
  is cancelled, and the status is `backedUp` when tapped, else `idle`.
- An upload's `Left` never touches `linked` or `pending`. `CancelledFailure` leaves `health` alone; `NetworkFailure` and
  `TimeoutFailure` set it offline and subscribe to `watchOnline()` unless one is already held (`??=`), so an offline
  episode holds one subscription however many retries fail (Review Focus 3); `UnauthorizedFailure` leaves it alone
  when tapped and sets it failed when silent, with no subscription; anything else sets it failed. A tap ends `failed`
  with the failure (`idle` when cancelled); an automatic run ends `idle`.
- Each `true` from `watchOnline()`, every `appPaused()` and every `appResumed()` (after moving `today`) back up
  silently when `linked`, `pending` and not busy. Not busy rather than `idle`: after a tapped `NetworkFailure` the
  status stays `failed`, and the reconnection must still retry.
- `backUp()` returns while busy. Linked, it uploads interactively with no `checking`. Unlinked, it emits `checking` and
  lists Drive interactively: a `Left` ends `failed` (`idle` when cancelled) with `health` and `linked` unchanged and no
  subscription; copies end `found` with them and upload nothing; none upload (Review Focus 1).
- `backUpOver()` and `restoreInstead()` act only from `found`, `restore(copy)` only from `choosing`, and
  `cancelRestore()` only from either, back to `idle`, so an equal `found` or `choosing` reaches the card's listener
  again (state-management-patterns.md, "Confirm-then-continue"). `chooseCopy()` returns while busy, then emits
  `listing` and `choosing` with the copies, or `failed` (`idle` when cancelled). `restore` emits `restoring`, then
  `restored` with `linked: true`, or `failed`. The restore's `markTablesUpdated` arrives through `watchChanges()` and
  marks `pending`, so the next pause uploads the restored data as the newest copy.
- `_readLatest()` moves `lastBackupAt` only forward: an older copy, none or a `Left` emits nothing (D6's Truth).
- `if (isClosed) return;` follows every await and opens both listeners; `close()` cancels both subscriptions.

How the tests work:
- `build([stored])` installs a fresh `InMemoryStorage`, seeded under `'BackupCubit'` when given, builds the Cubit on
  `clock`, records its states and then calls `start()`, as Task 8's registration will. `_linked` and
  `_linkedPending` are a linked install's stored maps.
- `changes` and `online` are single-subscription `StreamController`s behind `watchChanges()` and `watchOnline()`, so
  `hasListener` shows each subscription, and a second listen to `online` would throw. `online.onListen` adding `true`
  plays Android sending the current network on listen. `verify(...).called(n)` counts only calls not verified before,
  which the retry tests rely on.
- `settle()` is one zero-length timer, by which every microtask hop of the mocked futures and streams has run;
  `statuses()` settles, then maps the recorded states. `uploads` and `lists` stub `backUp(interactive:)` and
  `copies()`; `verifyNoUpload` checks both kinds of upload.
- `Failure` has no value equality; the states' `props` compare it by identity, which holds for the top-level consts.
- The hydration tests build the Cubit without `start()`; the round trip pins the stored map, the UTC string included.

- [ ] **Step 1: Add the fake Cubit** — `test/support/backup.dart`

Task 6 leaves this file with the `connectivity_plus` import, with
`package:oil/features/backup/model/backup_copy.dart` as its last `package:oil` import (`data/` sorts before
`model/`), and with `class MockBackupRepository extends Mock implements BackupRepository {}`.

Replace

```dart
import 'package:connectivity_plus/connectivity_plus.dart';
```

with

```dart
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
```

and replace

```dart
import 'package:oil/features/backup/model/backup_copy.dart';
```

with

```dart
import 'package:oil/features/backup/model/backup_copy.dart';
import 'package:oil/features/backup/view_model/backup_cubit.dart';
import 'package:oil/features/backup/view_model/backup_state.dart';
```

and replace

```dart
class MockBackupRepository extends Mock implements BackupRepository {}
```

with

```dart
class MockBackupRepository extends Mock implements BackupRepository {}

class FakeBackupCubit extends Cubit<BackupState> implements BackupCubit {
  FakeBackupCubit(super.initialState);

  final calls = <String>[];
  final restored = <BackupCopy>[];

  @override
  BackupRepository get repository => throw UnimplementedError();

  @override
  DateTime Function() get now => throw UnimplementedError();

  @override
  void start() => calls.add('start');

  @override
  void appResumed() => calls.add('appResumed');

  @override
  void appPaused() => calls.add('appPaused');

  @override
  Future<void> backUp() async => calls.add('backUp');

  @override
  Future<void> backUpOver() async => calls.add('backUpOver');

  @override
  void restoreInstead() => calls.add('restoreInstead');

  @override
  Future<void> chooseCopy() async => calls.add('chooseCopy');

  @override
  Future<void> restore(BackupCopy copy) async {
    calls.add('restore');
    restored.add(copy);
  }

  @override
  void cancelRestore() => calls.add('cancelRestore');

  void push(BackupState state) => emit(state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
```

- [ ] **Step 2: Write the failing tests**

`test/features/backup/view_model/backup_cubit_test.dart`:

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/backup/data/backup_repository.dart';
import 'package:oil/features/backup/model/backup_copy.dart';
import 'package:oil/features/backup/view_model/backup_cubit.dart';
import 'package:oil/features/backup/view_model/backup_state.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../support/backup.dart';
import '../../../support/hydrated_storage_stub.dart';

const _offline = NetworkFailure('x');
const _timeout = TimeoutFailure('x');
const _unauthorized = UnauthorizedFailure('x');
const _cancelled = CancelledFailure('x');
const _server = ServerFailure('x');
const _invalid = InvalidBackupFailure('x');

final _today = DateTime(2026, 10, 10);
final _older = sampleCopy(id: 'copy-1', createdAt: DateTime(2026, 10, 9, 14));
final _copy = sampleCopy(id: 'copy-2', createdAt: DateTime(2026, 10, 10, 9));

const _linked = {'lastBackupAt': null, 'linked': true, 'pending': false};
const _linkedPending = {'lastBackupAt': null, 'linked': true, 'pending': true};

void main() {
  late MockBackupRepository repository;
  late StreamController<Either<Failure, Unit>> changes;
  late StreamController<Either<Failure, bool>> online;
  late DateTime clock;
  late InMemoryStorage storage;
  late List<BackupState> states;

  setUpAll(() => registerFallbackValue(sampleCopy()));

  setUp(() {
    repository = MockBackupRepository();
    changes = StreamController();
    online = StreamController();
    clock = DateTime(2026, 10, 10, 9, 30);
    states = [];
    when(() => repository.watchChanges()).thenAnswer((_) => changes.stream);
    when(() => repository.watchOnline()).thenAnswer((_) => online.stream);
    when(() => repository.latest()).thenAnswer((_) async => const Right(null));
  });

  BackupCubit build([Map<String, dynamic>? stored]) {
    storage = installHydratedStorageStub(
      stored == null ? null : {'BackupCubit': stored},
    );
    final cubit = BackupCubit(repository: repository, now: () => clock);
    addTearDown(cubit.close);
    cubit.stream.listen(states.add);
    cubit.start();
    return cubit;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Future<List<BackupStatus>> statuses() async {
    await settle();
    return [for (final state in states) state.status];
  }

  void uploads({
    required bool interactive,
    required Either<Failure, BackupCopy> result,
  }) => when(
    () => repository.backUp(interactive: interactive),
  ).thenAnswer((_) async => result);

  void lists(Either<Failure, List<BackupCopy>> result) =>
      when(() => repository.copies()).thenAnswer((_) async => result);

  void verifyNoUpload() => verifyNever(
    () => repository.backUp(interactive: any(named: 'interactive')),
  );

  group('the state', () {
    test('checking through restoring are busy, the rest not', () {
      expect(
        [
          for (final status in BackupStatus.values)
            BackupState(today: _today, status: status).isBusy,
        ],
        [false, true, true, true, true, true, true, true, false, false, false],
      );
    });

    test('copyWith keeps failure and copies unless the status changes', () {
      final found = BackupState(
        today: _today,
        status: BackupStatus.found,
        copies: [_copy],
      );
      final failed = BackupState(
        today: _today,
        status: BackupStatus.failed,
        failure: _server,
      );

      expect(found.copyWith(pending: true).copies, [_copy]);
      expect(found.copyWith(status: BackupStatus.idle).copies, isEmpty);
      expect(failed.copyWith(pending: true).failure, same(_server));
      expect(failed.copyWith(status: BackupStatus.idle).failure, isNull);
    });
  });

  group('hydration', () {
    test('restores the last backup, linked and pending under its prefix', () {
      const stored = {
        'lastBackupAt': '2026-10-10T07:00:00.000Z',
        'linked': true,
        'pending': true,
      };
      installHydratedStorageStub({'BackupCubit': stored});

      final cubit = BackupCubit(repository: repository, now: () => clock);
      addTearDown(cubit.close);

      expect(cubit.storagePrefix, 'BackupCubit');
      expect(
        cubit.state,
        BackupState(
          today: _today,
          lastBackupAt: DateTime.utc(2026, 10, 10, 7).toLocal(),
          linked: true,
          pending: true,
        ),
      );
      expect(cubit.toJson(cubit.state), stored);
    });

    test('a bad shape starts unlinked with nothing pending', () {
      for (final stored in [
        <String, dynamic>{},
        {'lastBackupAt': 42, 'linked': true, 'pending': true},
        {'lastBackupAt': null, 'linked': 'yes', 'pending': true},
        {'lastBackupAt': null, 'linked': true},
      ]) {
        installHydratedStorageStub({'BackupCubit': stored});

        final cubit = BackupCubit(repository: repository, now: () => clock);
        addTearDown(cubit.close);

        expect(cubit.state, BackupState(today: _today), reason: '$stored');
      }
    });
  });

  group('pending', () {
    test('a change marks pending once and stores it', () async {
      build();

      changes
        ..add(const Right(unit))
        ..add(const Right(unit));
      await settle();

      expect(states, [BackupState(today: _today, pending: true)]);
      expect(storage.read('BackupCubit'), {
        'lastBackupAt': null,
        'linked': false,
        'pending': true,
      });
    });

    test('a pause backs up a linked install with changes, silently', () async {
      uploads(interactive: false, result: Right(_copy));
      final cubit = build(_linked);

      changes.add(const Right(unit));
      await settle();
      cubit.appPaused();
      await settle();

      verify(() => repository.backUp(interactive: false)).called(1);
      expect(await statuses(), [
        BackupStatus.idle,
        BackupStatus.autoBackingUp,
        BackupStatus.idle,
      ]);
      expect(
        cubit.state,
        BackupState(today: _today, lastBackupAt: _copy.createdAt, linked: true),
      );
    });

    test('a pause without changes uploads nothing', () async {
      final cubit = build(_linked);

      cubit.appPaused();
      await settle();

      verifyNoUpload();
    });

    test('a pause on an unlinked install uploads nothing', () async {
      final cubit = build();
      changes.add(const Right(unit));
      await settle();

      cubit.appPaused();
      await settle();

      verifyNoUpload();
    });

    test('a linked install with changes backs up when it starts', () async {
      uploads(interactive: false, result: Right(_copy));
      final cubit = build(_linkedPending);
      await settle();

      verify(() => repository.backUp(interactive: false)).called(1);
      verifyNever(() => repository.latest());
      expect(await statuses(), [BackupStatus.autoBackingUp, BackupStatus.idle]);
      expect(cubit.state.pending, isFalse);
    });

    test(
      'a write during an upload keeps pending and the running status',
      () async {
        final upload = Completer<Either<Failure, BackupCopy>>();
        when(
          () => repository.backUp(interactive: true),
        ).thenAnswer((_) => upload.future);
        final cubit = build(_linked);

        final tapping = cubit.backUp();
        changes.add(const Right(unit));
        await settle();

        expect(cubit.state.status, BackupStatus.backingUp);
        expect(cubit.state.pending, isTrue);

        upload.complete(Right(_copy));
        await tapping;

        expect(
          cubit.state,
          BackupState(
            today: _today,
            lastBackupAt: _copy.createdAt,
            linked: true,
            pending: true,
            status: BackupStatus.backedUp,
          ),
        );
      },
    );

    test(
      'resuming moves today and backs up a linked install with changes',
      () async {
        uploads(interactive: false, result: Right(_copy));
        final cubit = build(_linked);
        changes.add(const Right(unit));
        await settle();

        cubit.appResumed();
        await settle();
        verify(() => repository.backUp(interactive: false)).called(1);

        clock = DateTime(2026, 10, 11, 8);
        cubit.appResumed();
        await settle();

        verifyNoUpload();
        expect(
          cubit.state,
          BackupState(
            today: DateTime(2026, 10, 11),
            lastBackupAt: _copy.createdAt,
            linked: true,
          ),
        );
      },
    );

    test('resuming the same day without a link emits nothing', () async {
      final cubit = build();

      cubit.appResumed();
      await settle();

      expect(states, isEmpty);
      verifyNoUpload();
    });
  });

  for (final failure in [_offline, _timeout]) {
    group('a silent ${failure.runtimeType}', () {
      test('turns health offline and keeps pending and linked', () async {
        uploads(interactive: false, result: Left(failure));
        final cubit = build(_linkedPending);
        await settle();
        cubit.appPaused();
        await settle();

        expect(
          cubit.state,
          BackupState(
            today: _today,
            linked: true,
            pending: true,
            health: BackupHealth.offline,
          ),
        );
        verify(() => repository.backUp(interactive: false)).called(2);
        verify(() => repository.watchOnline()).called(1);
        expect(online.hasListener, isTrue);
      });

      test('retries once per return online on one subscription', () async {
        online.onListen = () => online.add(const Right(true));
        uploads(interactive: false, result: Left(failure));
        final cubit = build(_linkedPending);
        await settle();

        verify(() => repository.backUp(interactive: false)).called(2);

        online
          ..add(const Right(false))
          ..add(const Right(true));
        await settle();

        verify(() => repository.backUp(interactive: false)).called(1);
        verify(() => repository.watchOnline()).called(1);

        uploads(interactive: false, result: Right(_copy));
        online
          ..add(const Right(false))
          ..add(const Right(true));
        await settle();

        verify(() => repository.backUp(interactive: false)).called(1);
        expect(online.hasListener, isFalse);
        expect(
          cubit.state,
          BackupState(
            today: _today,
            lastBackupAt: _copy.createdAt,
            linked: true,
          ),
        );
      });
    });
  }

  test('back online after a tapped NetworkFailure retries silently', () async {
    uploads(interactive: true, result: const Left(_offline));
    uploads(interactive: false, result: Right(_copy));
    final cubit = build(_linked);
    changes.add(const Right(unit));
    await settle();

    await cubit.backUp();

    expect(cubit.state.status, BackupStatus.failed);
    expect(cubit.state.health, BackupHealth.offline);

    online.add(const Right(true));
    await settle();

    verify(() => repository.backUp(interactive: false)).called(1);
    expect(cubit.state.status, BackupStatus.idle);
    expect(cubit.state.health, BackupHealth.ok);
  });

  test('a silent UnauthorizedFailure turns health failed, no subscription, '
      'and the next pause tries again', () async {
    uploads(interactive: false, result: const Left(_unauthorized));
    final cubit = build(_linkedPending);
    await settle();

    expect(
      cubit.state,
      BackupState(
        today: _today,
        linked: true,
        pending: true,
        health: BackupHealth.failed,
      ),
    );
    verifyNever(() => repository.watchOnline());

    cubit.appPaused();
    await settle();

    verify(() => repository.backUp(interactive: false)).called(2);
  });

  test('a tap after it uploads interactively without checking', () async {
    uploads(interactive: false, result: const Left(_unauthorized));
    uploads(interactive: true, result: Right(_copy));
    final cubit = build(_linkedPending);
    await settle();
    states.clear();

    await cubit.backUp();

    verifyNever(() => repository.copies());
    expect(await statuses(), [BackupStatus.backingUp, BackupStatus.backedUp]);
    expect(
      cubit.state,
      BackupState(
        today: _today,
        lastBackupAt: _copy.createdAt,
        linked: true,
        status: BackupStatus.backedUp,
      ),
    );
  });

  group('a tap on a linked install', () {
    test('backs up, and a second tap while busy calls nothing', () async {
      final upload = Completer<Either<Failure, BackupCopy>>();
      when(
        () => repository.backUp(interactive: true),
      ).thenAnswer((_) => upload.future);
      final cubit = build(_linked);

      final tapping = cubit.backUp();
      await cubit.backUp();
      await cubit.chooseCopy();
      cubit.appPaused();
      upload.complete(Right(_copy));
      await tapping;

      verify(() => repository.backUp(interactive: true)).called(1);
      verifyNever(() => repository.backUp(interactive: false));
      verifyNever(() => repository.copies());
      expect(await statuses(), [BackupStatus.backingUp, BackupStatus.backedUp]);
    });

    test('ends failed on UnauthorizedFailure, health unchanged', () async {
      uploads(interactive: true, result: const Left(_unauthorized));
      final cubit = build(_linked);

      await cubit.backUp();

      expect(
        cubit.state,
        BackupState(
          today: _today,
          linked: true,
          status: BackupStatus.failed,
          failure: _unauthorized,
        ),
      );
      verifyNever(() => repository.watchOnline());
    });

    test('ends idle when cancelled, health unchanged', () async {
      uploads(interactive: true, result: const Left(_cancelled));
      final cubit = build(_linked);

      await cubit.backUp();

      expect(await statuses(), [BackupStatus.backingUp, BackupStatus.idle]);
      expect(cubit.state, BackupState(today: _today, linked: true));
    });

    test('ends failed with health failed on any other failure', () async {
      uploads(interactive: true, result: const Left(_server));
      final cubit = build(_linked);

      await cubit.backUp();

      expect(
        cubit.state,
        BackupState(
          today: _today,
          linked: true,
          health: BackupHealth.failed,
          status: BackupStatus.failed,
          failure: _server,
        ),
      );
    });
  });

  group('the first tap on an unlinked install', () {
    test('with copies on Drive asks first and uploads nothing', () async {
      lists(Right([_copy, _older]));
      final cubit = build();

      await cubit.backUp();

      expect(await statuses(), [BackupStatus.checking, BackupStatus.found]);
      expect(
        cubit.state,
        BackupState(
          today: _today,
          status: BackupStatus.found,
          copies: [_copy, _older],
        ),
      );
      verifyNoUpload();
    });

    test('with none links and uploads', () async {
      lists(const Right([]));
      uploads(interactive: true, result: Right(_copy));
      final cubit = build();

      await cubit.backUp();

      expect(await statuses(), [
        BackupStatus.checking,
        BackupStatus.backingUp,
        BackupStatus.backedUp,
      ]);
      expect(states[1].linked, isTrue);
      expect(cubit.state.lastBackupAt, _copy.createdAt);
    });

    test(
      'ends failed when the list fails: no upload, still unlinked',
      () async {
        lists(const Left(_offline));
        final cubit = build();

        await cubit.backUp();

        expect(
          cubit.state,
          BackupState(
            today: _today,
            status: BackupStatus.failed,
            failure: _offline,
          ),
        );
        verifyNoUpload();
        verifyNever(() => repository.watchOnline());
      },
    );

    test('ends idle when the picker is cancelled', () async {
      lists(const Left(_cancelled));
      final cubit = build();

      await cubit.backUp();

      expect(await statuses(), [BackupStatus.checking, BackupStatus.idle]);
      expect(cubit.state, BackupState(today: _today));
    });

    test('backUpOver from the question links and uploads', () async {
      lists(Right([_older]));
      uploads(interactive: true, result: Right(_copy));
      final cubit = build();

      await cubit.backUp();
      await cubit.backUpOver();

      expect(await statuses(), [
        BackupStatus.checking,
        BackupStatus.found,
        BackupStatus.backingUp,
        BackupStatus.backedUp,
      ]);
      expect(
        cubit.state,
        BackupState(
          today: _today,
          lastBackupAt: _copy.createdAt,
          linked: true,
          status: BackupStatus.backedUp,
        ),
      );
    });

    test('restoreInstead chooses among the same copies', () async {
      lists(Right([_copy, _older]));
      final cubit = build();

      await cubit.backUp();
      cubit.restoreInstead();

      verify(() => repository.copies()).called(1);
      expect(
        cubit.state,
        BackupState(
          today: _today,
          status: BackupStatus.choosing,
          copies: [_copy, _older],
        ),
      );
    });

    test('a dismissed question or a cancelled restore stays unlinked, '
        'and a later pause uploads nothing', () async {
      lists(Right([_copy]));
      final cubit = build();
      changes.add(const Right(unit));
      await settle();

      await cubit.backUp();
      cubit.cancelRestore();
      cubit.appPaused();
      await cubit.backUp();
      cubit.restoreInstead();
      cubit.cancelRestore();
      cubit.appPaused();
      await cubit.chooseCopy();
      cubit.cancelRestore();
      cubit.appPaused();
      await settle();

      expect(cubit.state, BackupState(today: _today, pending: true));
      verifyNoUpload();
    });
  });

  group('restore', () {
    test('chooseCopy lists the copies to choose from', () async {
      lists(Right([_copy, _older]));
      final cubit = build();

      await cubit.chooseCopy();

      expect(await statuses(), [BackupStatus.listing, BackupStatus.choosing]);
      expect(cubit.state.copies, [_copy, _older]);
    });

    test('chooseCopy ends failed, or idle when cancelled', () async {
      lists(const Left(_server));
      final cubit = build();

      await cubit.chooseCopy();

      expect(
        cubit.state,
        BackupState(
          today: _today,
          status: BackupStatus.failed,
          failure: _server,
        ),
      );

      lists(const Left(_cancelled));
      await cubit.chooseCopy();

      expect(cubit.state, BackupState(today: _today));
    });

    test('restores the chosen copy and links the install', () async {
      lists(Right([_copy, _older]));
      when(
        () => repository.restore(_older),
      ).thenAnswer((_) async => const Right(unit));
      final cubit = build();

      await cubit.chooseCopy();
      await cubit.restore(_older);

      verify(() => repository.restore(_older)).called(1);
      expect(await statuses(), [
        BackupStatus.listing,
        BackupStatus.choosing,
        BackupStatus.restoring,
        BackupStatus.restored,
      ]);
      expect(
        cubit.state,
        BackupState(today: _today, linked: true, status: BackupStatus.restored),
      );
    });

    test('a failed restore ends failed and stays unlinked', () async {
      lists(Right([_copy]));
      when(
        () => repository.restore(_copy),
      ).thenAnswer((_) async => const Left(_invalid));
      final cubit = build();

      await cubit.chooseCopy();
      await cubit.restore(_copy);

      expect(
        cubit.state,
        BackupState(
          today: _today,
          status: BackupStatus.failed,
          failure: _invalid,
        ),
      );
    });

    test(
      'cancelRestore returns to idle so the same list can open again',
      () async {
        lists(Right([_copy]));
        final cubit = build();

        await cubit.chooseCopy();
        cubit.cancelRestore();
        await cubit.chooseCopy();

        expect(await statuses(), [
          BackupStatus.listing,
          BackupStatus.choosing,
          BackupStatus.idle,
          BackupStatus.listing,
          BackupStatus.choosing,
        ]);
      },
    );

    test('nothing restores, uploads or cancels outside its status', () async {
      final cubit = build();

      await cubit.restore(_copy);
      await cubit.backUpOver();
      cubit.restoreInstead();
      cubit.cancelRestore();
      await settle();

      expect(states, isEmpty);
      verifyNever(() => repository.restore(any()));
      verifyNoUpload();
    });
  });

  group('the last backup on start', () {
    test('a newer copy on Drive moves it forward', () async {
      when(() => repository.latest()).thenAnswer((_) async => Right(_copy));
      final cubit = build({
        ..._linked,
        'lastBackupAt': _older.createdAt.toUtc().toIso8601String(),
      });
      await settle();

      expect(cubit.state.lastBackupAt, _copy.createdAt);
    });

    for (final (name, result) in [
      ('an older copy', Right<Failure, BackupCopy?>(_older)),
      ('no copy', const Right<Failure, BackupCopy?>(null)),
      ('a failure', const Left<Failure, BackupCopy?>(_offline)),
    ]) {
      test('$name changes nothing', () async {
        when(() => repository.latest()).thenAnswer((_) async => result);
        final cubit = build({
          ..._linked,
          'lastBackupAt': _copy.createdAt.toUtc().toIso8601String(),
        });
        await settle();

        verify(() => repository.latest()).called(1);
        expect(cubit.state.lastBackupAt, _copy.createdAt);
        expect(states, isEmpty);
      });
    }

    test('an unlinked install never reads Drive', () async {
      build();
      await settle();

      verifyNever(() => repository.latest());
      verifyNever(() => repository.copies());
      verifyNoUpload();
    });
  });

  test('a call that lands after close emits nothing', () async {
    final upload = Completer<Either<Failure, BackupCopy>>();
    when(
      () => repository.backUp(interactive: true),
    ).thenAnswer((_) => upload.future);
    final cubit = build(_linked);

    final tapping = cubit.backUp();
    await cubit.close();
    upload.complete(Right(_copy));
    await tapping;

    expect(await statuses(), [BackupStatus.backingUp]);
  });

  test('close cancels both subscriptions', () async {
    uploads(interactive: false, result: const Left(_offline));
    final cubit = build(_linkedPending);
    await settle();

    expect(changes.hasListener, isTrue);
    expect(online.hasListener, isTrue);

    await cubit.close();

    expect(changes.hasListener, isFalse);
    expect(online.hasListener, isFalse);
  });

  test('the note promises the copies the repository keeps', () {
    expect(BackupRepository.keptCopies, 3);
    for (final code in ['ar', 'en']) {
      expect(
        lookupAppLocalizations(Locale(code)).backupNote,
        contains('${BackupRepository.keptCopies}'),
      );
    }
  });
}
```

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/features/backup/view_model/backup_cubit_test.dart`
Expected: the file does not compile — `Error: Error when reading
'lib/features/backup/view_model/backup_cubit.dart': No such file or directory` and the same for `backup_state.dart`, in
the test and in `test/support/backup.dart`, then `Some tests failed.` Until Step 4, Tasks 5 and 6's tests, which import
`test/support/backup.dart`, fail the same way.

- [ ] **Step 4: The state**

`lib/features/backup/view_model/backup_state.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../model/backup_copy.dart';

enum BackupHealth { ok, offline, failed }

enum BackupStatus {
  idle,
  checking,
  backingUp,
  autoBackingUp,
  listing,
  found,
  choosing,
  restoring,
  backedUp,
  restored,
  failed,
}

final class BackupState extends Equatable {
  final DateTime today;
  final DateTime? lastBackupAt;
  final bool linked;
  final bool pending;
  final BackupHealth health;
  final BackupStatus status;
  final Failure? failure;
  final List<BackupCopy> copies;

  const BackupState({
    required this.today,
    this.lastBackupAt,
    this.linked = false,
    this.pending = false,
    this.health = BackupHealth.ok,
    this.status = BackupStatus.idle,
    this.failure,
    this.copies = const [],
  });

  bool get isBusy => switch (status) {
    BackupStatus.idle ||
    BackupStatus.backedUp ||
    BackupStatus.restored ||
    BackupStatus.failed => false,
    _ => true,
  };

  BackupState copyWith({
    DateTime? today,
    DateTime? lastBackupAt,
    bool? linked,
    bool? pending,
    BackupHealth? health,
    BackupStatus? status,
    Failure? failure,
    List<BackupCopy>? copies,
  }) => BackupState(
    today: today ?? this.today,
    lastBackupAt: lastBackupAt ?? this.lastBackupAt,
    linked: linked ?? this.linked,
    pending: pending ?? this.pending,
    health: health ?? this.health,
    status: status ?? this.status,
    failure: failure ?? (status == null ? this.failure : null),
    copies: copies ?? (status == null ? this.copies : const []),
  );

  @override
  List<Object?> get props => [
    today,
    lastBackupAt,
    linked,
    pending,
    health,
    status,
    failure,
    copies,
  ];
}
```

- [ ] **Step 5: The Cubit**

`lib/features/backup/view_model/backup_cubit.dart`:

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';

import '../../../core/error/failures.dart';
import '../data/backup_repository.dart';
import '../model/backup_copy.dart';
import 'backup_state.dart';

class BackupCubit extends HydratedCubit<BackupState> {
  final BackupRepository repository;
  final DateTime Function() now;
  StreamSubscription<Either<Failure, Unit>>? _changes;
  StreamSubscription<Either<Failure, bool>>? _online;
  var _changeCount = 0;

  BackupCubit({required this.repository, this.now = DateTime.now})
    : super(BackupState(today: _dateOf(now())));

  @override
  String get storagePrefix => 'BackupCubit';

  void start() {
    final previous = _changes;
    _changes = repository.watchChanges().listen((_) {
      if (isClosed) return;
      _changeCount++;
      if (!state.pending) emit(state.copyWith(pending: true));
    });
    previous?.cancel();
    if (state.linked && !state.pending) {
      _readLatest();
    } else {
      _backUpIfDue();
    }
  }

  void appResumed() {
    final today = _dateOf(now());
    if (today != state.today) emit(state.copyWith(today: today));
    _backUpIfDue();
  }

  void appPaused() => _backUpIfDue();

  Future<void> backUp() async {
    if (state.isBusy) return;
    if (state.linked) return _upload(interactive: true);
    emit(state.copyWith(status: BackupStatus.checking));
    final result = await repository.copies();
    if (isClosed) return;
    final next = result.fold(
      _ended,
      (copies) => copies.isEmpty
          ? null
          : state.copyWith(status: BackupStatus.found, copies: copies),
    );
    if (next == null) return _upload(interactive: true);
    emit(next);
  }

  Future<void> backUpOver() async {
    if (state.status != BackupStatus.found) return;
    return _upload(interactive: true);
  }

  void restoreInstead() {
    if (state.status != BackupStatus.found) return;
    emit(state.copyWith(status: BackupStatus.choosing, copies: state.copies));
  }

  Future<void> chooseCopy() async {
    if (state.isBusy) return;
    emit(state.copyWith(status: BackupStatus.listing));
    final result = await repository.copies();
    if (isClosed) return;
    emit(
      result.fold(
        _ended,
        (copies) =>
            state.copyWith(status: BackupStatus.choosing, copies: copies),
      ),
    );
  }

  Future<void> restore(BackupCopy copy) async {
    if (state.status != BackupStatus.choosing) return;
    emit(state.copyWith(status: BackupStatus.restoring));
    final result = await repository.restore(copy);
    if (isClosed) return;
    emit(
      result.fold(
        _ended,
        (_) => state.copyWith(linked: true, status: BackupStatus.restored),
      ),
    );
  }

  void cancelRestore() {
    if (state.status != BackupStatus.found &&
        state.status != BackupStatus.choosing) {
      return;
    }
    emit(state.copyWith(status: BackupStatus.idle));
  }

  void _backUpIfDue() {
    if (state.linked && state.pending && !state.isBusy) {
      _upload(interactive: false);
    }
  }

  Future<void> _upload({required bool interactive}) async {
    final changes = _changeCount;
    emit(
      state.copyWith(
        linked: true,
        status: interactive
            ? BackupStatus.backingUp
            : BackupStatus.autoBackingUp,
      ),
    );
    final result = await repository.backUp(interactive: interactive);
    if (isClosed) return;
    result.fold(
      (failure) {
        final health = switch (failure) {
          CancelledFailure() => null,
          UnauthorizedFailure() when interactive => null,
          NetworkFailure() || TimeoutFailure() => BackupHealth.offline,
          _ => BackupHealth.failed,
        };
        if (health == BackupHealth.offline) _waitForNetwork();
        emit(_ended(failure, tapped: interactive, health: health));
      },
      (copy) {
        _online?.cancel();
        _online = null;
        emit(
          state.copyWith(
            lastBackupAt: copy.createdAt,
            pending: _changeCount != changes,
            health: BackupHealth.ok,
            status: interactive ? BackupStatus.backedUp : BackupStatus.idle,
          ),
        );
      },
    );
  }

  void _waitForNetwork() {
    _online ??= repository.watchOnline().listen((result) {
      if (isClosed) return;
      if (result.getOrElse(() => false)) _backUpIfDue();
    });
  }

  Future<void> _readLatest() async {
    final result = await repository.latest();
    if (isClosed) return;
    final at = result.fold((_) => null, (copy) => copy?.createdAt);
    final last = state.lastBackupAt;
    if (at == null || (last != null && !at.isAfter(last))) return;
    emit(state.copyWith(lastBackupAt: at));
  }

  BackupState _ended(
    Failure failure, {
    bool tapped = true,
    BackupHealth? health,
  }) => tapped && failure is! CancelledFailure
      ? state.copyWith(
          health: health,
          status: BackupStatus.failed,
          failure: failure,
        )
      : state.copyWith(health: health, status: BackupStatus.idle);

  static DateTime _dateOf(DateTime clock) =>
      DateTime(clock.year, clock.month, clock.day);

  @override
  BackupState? fromJson(Map<String, dynamic> json) {
    final at = json['lastBackupAt'];
    final linked = json['linked'];
    final pending = json['pending'];
    if (at is! String? || linked is! bool || pending is! bool) return null;
    return BackupState(
      today: _dateOf(now()),
      lastBackupAt: at == null ? null : DateTime.tryParse(at)?.toLocal(),
      linked: linked,
      pending: pending,
    );
  }

  @override
  Map<String, dynamic>? toJson(BackupState state) => {
    'lastBackupAt': state.lastBackupAt?.toUtc().toIso8601String(),
    'linked': state.linked,
    'pending': state.pending,
  };

  @override
  Future<void> close() async {
    await _changes?.cancel();
    await _online?.cancel();
    return super.close();
  }
}
```

- [ ] **Step 6: Run the tests to see them pass**

Run: `flutter test test/features/backup/view_model/backup_cubit_test.dart`
Expected: `+44: All tests passed!` (2 state, 2 hydration, 8 pending, 4 offline (two per failure), 3 on a tapped
network failure and the account, 4 tapped, 7 first-tap, 6 restore, 5 last-backup, 3 close and note).

- [ ] **Step 7: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1237: All tests passed!` (1193 after Task 6, and these 44).

- [ ] **Step 8: Format and commit**

```bash
dart format lib/features/backup/view_model test/support/backup.dart test/features/backup/view_model
git add lib/features/backup/view_model test/support/backup.dart test/features/backup/view_model
git commit -m "Add BackupCubit, the app-scoped backup ViewModel" -m "BackupCubit is a HydratedCubit that persists lastBackupAt, linked and pending under 'BackupCubit'. start() counts the database's writes into pending, then a linked install backs up silently when pending, or reads Drive's latest copy, which only moves lastBackupAt forward. A pause, a resume and each return online back up silently when linked, pending and not busy, and a write during an upload keeps pending. A network or timeout failure turns health offline and holds one watchOnline() subscription until a backup succeeds; a silent authorization failure turns it failed with no subscription; no failure clears linked. The first tap on an unlinked install lists Drive first and stops at found when copies exist; backUpOver(), restoreInstead(), chooseCopy(), restore() and cancelRestore() drive the sheets. test/support/backup.dart gains FakeBackupCubit." -m "Refs #24" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 8: DI, `OilApp`'s provider and the lifecycle

**Files:**
- Create: `lib/features/backup/backup_di.dart`
- Modify: `lib/core/di/dependency_injection.dart`, `lib/app/app.dart`
- Test: `test/features/backup/backup_di_test.dart` (new), `test/app/app_shell_test.dart` (extended)

No strings change in Task 8, and the ARB files are not touched.

**Interfaces:**
- Consumes: `BackupLocalDataSource({required this.db})` (Task 4); `BackupRemoteDataSource({required this.signIn,
  required this.connectivity})` (Task 5); `BackupRepository({required this.local, required this.remote})` (Task 6);
  `BackupCubit` (`repository`, `start()`, `appPaused()`, `appResumed()`), `BackupState` and `FakeBackupCubit`
  (Task 7); `GoogleSignIn.instance` (google_sign_in 7.2.0) and `Connectivity()` (connectivity_plus 7.3.2);
  `initTestDependencies()` (`test/support/dependencies.dart`); the generated `SettingsCompanion`.
- Produces:
  - `void initBackup()` in `lib/features/backup/backup_di.dart`: both data sources and the repository as lazy
    singletons, and `BackupCubit` as a lazy singleton started by its registration (`..start()`) and closed by its
    `dispose`. `initializeDependencies()` calls it last, after `initExport()`; get_it disposes the last registered
    first, so `sl.reset()` closes `BackupCubit` before the database.
  - `OilApp` provides `BlocProvider.value(value: sl<BackupCubit>())` after `LocaleCubit` and `SettingsCubit`.
    `_OilAppView` becomes a `StatefulWidget` whose state reads `BackupCubit` in `initState` and owns
    `AppLifecycleListener(onPause: backup.appPaused, onResume: backup.appResumed)`, disposed with it, the shape of
    `HomeView`'s. Every route under `OilApp` can read `BackupCubit`; Task 11's `pumpRouter`, which mounts the router
    without `OilApp`, provides `sl<BackupCubit>()` itself.

How it behaves (spec D1, D6, Base):
- Building the graph touches no channel: `GoogleSignIn.instance` is a plain `static final` singleton,
  `Connectivity()` a factory singleton that reads its platform only when a method runs, and the remote data source
  calls `initialize()` lazily on its first Drive call.
- `BackupCubit` starts unlinked on a fresh install and in every test, whose hydrated stub is empty, so `start()` only
  subscribes to `watchChanges()`, which is `db.tableUpdates()`: no `latest()`, no upload, no `checkConnectivity()`.
  Every test that pumps `OilApp` or calls `initializeDependencies` (`test/widget_test.dart`,
  `test/app/app_shell_test.dart`, `test/app/locale_switching_test.dart`, `test/app/routes/app_router_test.dart` and
  the six other `*_di_test.dart`) passes unchanged; a database write in them only flips `pending`.
- `main()` already calls `initHydratedCubit()` before `initializeDependencies()`, so the hydrated Cubit finds its
  storage when `OilApp` first reads it.
- `AppLifecycleListener` asserts each transition: `resumed` → `inactive` → `hidden` → `paused` calls `onPause` on
  the last step, and the way back calls `onResume` on `resumed`. `HomeView`'s own listener keeps calling
  `refreshDay()`.

How the tests work:
- `backup_di_test` mirrors `settings_di_test.dart`: shared instances, the `signIn` and `connectivity` the remote data
  source holds, the Cubit started by its registration (a real settings write marks `pending` and leaves it unlinked;
  `firstWhere` subscribes before the write, since the Cubit's broadcast stream replays nothing) and closed by
  `sl.reset()`.
- The app shell test swaps `sl`'s `BackupCubit` for a `FakeBackupCubit` before pumping `OilApp`. `unregister` drops
  the lazy singleton before it was ever built, so its `dispose` does not run, and `addTearDown` closes the fake, which
  the next `sl.reset()` does not. The lifecycle walks through `hidden` both ways, since `paused` straight from
  `resumed` fails the listener's assertion, and ends `resumed`, as `HomeView`'s test does.

- [ ] **Step 1: Write the failing tests**

`test/features/backup/backup_di_test.dart`:

```dart
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/backup/data/backup_local_data_source.dart';
import 'package:oil/features/backup/data/backup_remote_data_source.dart';
import 'package:oil/features/backup/data/backup_repository.dart';
import 'package:oil/features/backup/view_model/backup_cubit.dart';

import '../../support/dependencies.dart';

void main() {
  setUp(() async {
    await initTestDependencies();
  });

  test('one backup repository over one local and one remote data source', () {
    expect(sl<BackupRepository>(), same(sl<BackupRepository>()));
    expect(sl<BackupRepository>().local, same(sl<BackupLocalDataSource>()));
    expect(sl<BackupRepository>().remote, same(sl<BackupRemoteDataSource>()));
    expect(sl<BackupLocalDataSource>().db, same(sl<AppDatabase>()));
    expect(sl<BackupRemoteDataSource>().signIn, same(GoogleSignIn.instance));
    expect(sl<BackupRemoteDataSource>().connectivity, same(Connectivity()));
  });

  test(
    'one BackupCubit on the shared repository, unlinked and watching changes '
    'from its registration',
    () async {
      final cubit = sl<BackupCubit>();
      final db = sl<AppDatabase>();

      expect(cubit, same(sl<BackupCubit>()));
      expect(cubit.repository, same(sl<BackupRepository>()));
      expect(cubit.state.linked, isFalse);
      expect(cubit.state.pending, isFalse);

      final pending = cubit.stream.firstWhere((state) => state.pending);
      await db
          .update(db.settings)
          .write(const SettingsCompanion(defaultMinSealed: Value(4)));

      expect((await pending).linked, isFalse);
    },
  );

  test('a reset closes the BackupCubit', () async {
    final cubit = sl<BackupCubit>();

    await sl.reset();

    expect(cubit.isClosed, isTrue);
  });
}
```

`test/app/app_shell_test.dart`: replace

```dart
import 'package:oil/core/presentation/manager/locale/locale_cubit.dart';
```

with

```dart
import 'package:oil/core/presentation/manager/locale/locale_cubit.dart';
import 'package:oil/features/backup/view_model/backup_cubit.dart';
import 'package:oil/features/backup/view_model/backup_state.dart';
```

and replace

```dart
import '../support/dependencies.dart';
```

with

```dart
import '../support/backup.dart';
import '../support/dependencies.dart';
```

and replace

```dart
  test('the database is one shared instance', () {
```

with

```dart
  test('the backup cubit is registered as a shared singleton', () {
    expect(sl<BackupCubit>(), same(sl<BackupCubit>()));
  });

  test('the database is one shared instance', () {
```

and replace

```dart
    expect(
      settings.state,
      const SettingsLoaded(
        settings: ShopSettings(
          shopName: 'محل الجنزوري للزيوت',
          defaultMinSealed: 3,
        ),
      ),
    );
  });
}
```

with

```dart
    expect(
      settings.state,
      const SettingsLoaded(
        settings: ShopSettings(
          shopName: 'محل الجنزوري للزيوت',
          defaultMinSealed: 3,
        ),
      ),
    );
  });

  testWidgets(
    'the app provides the backup cubit and forwards pause and resume',
    (tester) async {
      final backup = FakeBackupCubit(
        BackupState(today: DateTime(2026, 10, 10)),
      );
      addTearDown(backup.close);
      await sl.unregister<BackupCubit>();
      sl.registerSingleton<BackupCubit>(backup);

      await tester.pumpWidget(const OilApp());
      await tester.pumpAndSettle();

      expect(
        tester.element(find.byType(HomeView)).read<BackupCubit>(),
        same(backup),
      );

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      expect(backup.calls, isEmpty);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(backup.calls, ['appPaused']);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(backup.calls, ['appPaused', 'appResumed']);
    },
  );
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/backup/backup_di_test.dart test/app/app_shell_test.dart`
Expected: `+6 -5: Some tests failed.` — the six existing shell tests pass; the first DI test fails with `Bad state:
GetIt: Object/factory with type BackupRepository is not registered inside GetIt.`, and the other two DI tests and both
new shell tests with the same message for `BackupCubit`.

- [ ] **Step 3: Register the feature**

`lib/features/backup/backup_di.dart`:

```dart
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/di/dependency_injection.dart';
import 'data/backup_local_data_source.dart';
import 'data/backup_remote_data_source.dart';
import 'data/backup_repository.dart';
import 'view_model/backup_cubit.dart';

void initBackup() {
  sl.registerLazySingleton(() => BackupLocalDataSource(db: sl()));
  sl.registerLazySingleton(
    () => BackupRemoteDataSource(
      signIn: GoogleSignIn.instance,
      connectivity: Connectivity(),
    ),
  );
  sl.registerLazySingleton(() => BackupRepository(local: sl(), remote: sl()));
  sl.registerLazySingleton(
    () => BackupCubit(repository: sl())..start(),
    dispose: (cubit) => cubit.close(),
  );
}
```

`lib/core/di/dependency_injection.dart`: replace

```dart
import '../../features/debts/debts_di.dart';
```

with

```dart
import '../../features/backup/backup_di.dart';
import '../../features/debts/debts_di.dart';
```

and replace

```dart
  initExport();
```

with

```dart
  initExport();
  initBackup();
```

- [ ] **Step 4: Provide the Cubit and forward the lifecycle**

`lib/app/app.dart`: replace

```dart
import '../core/presentation/manager/locale/locale_cubit.dart';
```

with

```dart
import '../core/presentation/manager/locale/locale_cubit.dart';
import '../features/backup/view_model/backup_cubit.dart';
```

and replace

```dart
        BlocProvider.value(value: sl<SettingsCubit>()),
      ],
```

with

```dart
        BlocProvider.value(value: sl<SettingsCubit>()),
        BlocProvider.value(value: sl<BackupCubit>()),
      ],
```

and replace

```dart
class _OilAppView extends StatelessWidget {
  const _OilAppView();

  @override
  Widget build(BuildContext context) {
```

with

```dart
class _OilAppView extends StatefulWidget {
  const _OilAppView();

  @override
  State<_OilAppView> createState() => _OilAppViewState();
}

class _OilAppViewState extends State<_OilAppView> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final backup = context.read<BackupCubit>();
    _lifecycle = AppLifecycleListener(
      onPause: backup.appPaused,
      onResume: backup.appResumed,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
```

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/backup/backup_di_test.dart test/app/app_shell_test.dart`
Expected: `+11: All tests passed!` (3 DI tests; the shell's 6 and its 2 new ones).

Run: `flutter test test/widget_test.dart test/app/app_shell_test.dart test/app/locale_switching_test.dart test/app/routes/app_router_test.dart test/features/backup/backup_di_test.dart test/features/debts/debts_di_test.dart test/features/export/export_di_test.dart test/features/home/home_di_test.dart test/features/products/products_di_test.dart test/features/sales/sales_di_test.dart test/features/settings/settings_di_test.dart`
Expected: `+62: All tests passed!` — every test that mounts `OilApp` or calls `initializeDependencies`, now with a
started `BackupCubit`, and none reaching a Google or connectivity channel (an unmocked one would fail with
`MissingPluginException`).

- [ ] **Step 6: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1242: All tests passed!` (1237 after Task 7, the 3 DI tests and the shell's 2 new ones).

- [ ] **Step 7: Format and commit**

```bash
dart format lib/features/backup/backup_di.dart lib/core/di/dependency_injection.dart lib/app/app.dart test/features/backup/backup_di_test.dart test/app/app_shell_test.dart
git add lib/features/backup/backup_di.dart lib/core/di/dependency_injection.dart lib/app/app.dart test/features/backup/backup_di_test.dart test/app/app_shell_test.dart
git commit -m "Register the backup feature and forward the app's lifecycle" -m "initBackup() registers both data sources and the repository as lazy singletons, and BackupCubit as one started by its registration and closed by its dispose, last after initExport(), so sl.reset() closes it before the database. OilApp provides it beside LocaleCubit and SettingsCubit, and _OilAppView, now stateful, forwards pause and resume to it through an AppLifecycleListener. An install starts unlinked, so start() only watches the database, and no test reaches Google or connectivity." -m "Refs #24" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 9: The wording and the three sheets

**Files:**
- Create: `lib/features/backup/view/widgets/backup_text.dart`,
  `lib/features/backup/view/widgets/backup_copies_sheet.dart`,
  `lib/features/backup/view/widgets/restore_confirm_sheet.dart`,
  `lib/features/backup/view/widgets/found_copies_sheet.dart`
- Test: `test/features/backup/view/widgets/backup_sheets_test.dart` (new)

No strings change in Task 9: Task 2 added every key the sheets read, and `cancel`, `dayToday` and `dayYesterday`
already exist. Nothing opens the sheets yet; Task 10's card does.

**Interfaces:**
- Consumes: `BackupCopy` (`createdAt`, local time) (Task 4); `l10n.backupDayTime(day, time)`, `backupChoose`,
  `restoreConfirmTitle`, `restoreConfirmBody`, `restorePendingWarning`, `backupRestore`, `backupFoundTitle`,
  `backupFoundBody(when)` and `backupThisPhone` (Task 2), and `cancel`; `relativeDay(l10n, languageCode, day,
  today:)` (`lib/core/presentation/utils/relative_day.dart`) and `AppFormat.time(value, languageCode)`; the kit's
  `showAppBottomSheet`, `AppBottomSheet`, `DividedList`, `AppListTile` and `FormFooter`; `AppIcons.restore`,
  `AppIcons.warning`, `AppIcons.backup`; `AppTone.warning`, `AppTone.info`, `AppTone.danger`; `TS.regular13`;
  `context.l10n`, `context.locale` (the language code) and `context.colorScheme`; in `test/support/backup.dart`,
  `sampleCopy({String id, DateTime? createdAt, int size})` (Task 5); `launcherApp`, `testLocales` and
  `expectMeetsGuidelines` (`test/support/pump_app.dart`).
- Produces:
  - `String backupWhen(AppLocalizations l10n, String languageCode, DateTime at, {required DateTime today})`:
    «النهارده 2:14 م», «امبارح 9:05 م», «7 أكتوبر 9:30 ص»; «Today 2:14 PM» in English. Task 10's card and all three
    sheets word a copy's time with it. Home's pill does not: it shows the time alone today (Task 12), and home
    imports only `BackupCubit` and `BackupState` from backup.
  - `Future<BackupCopy?> showBackupCopiesSheet(BuildContext context, {required List<BackupCopy> copies, required
    DateTime today})`: the tapped copy, or null when dismissed.
  - `Future<bool?> showRestoreConfirmSheet(BuildContext context, BackupCopy copy, {required DateTime today, required
    bool pending})`: `true` for «استرجاع نسخة», `false` for «إلغاء», null when dismissed.
  - `Future<bool?> showFoundCopiesSheet(BuildContext context, BackupCopy latest, {required DateTime today})`: `true`
    for «استرجاع نسخة», `false` for «نسخ الموبايل ده», null when dismissed.

How it behaves (spec "The card and sheets", D7, D8's Sheets):
- `backupWhen` is `backupDayTime(relativeDay(…), AppFormat.time(…))`, as debts words a payment's day.
- The copies sheet is `AppBottomSheet(title: backupChoose, icon: AppIcons.restore)` over a `DividedList` with one
  tappable `AppListTile` per copy, titled `backupWhen`. It keeps the order it is given: `copies()` asks Drive for
  `createdTime desc` (spec D3), so the newest is first and the sheet sorts nothing.
- The confirmation has the shape of `showStopProductSheet`: `restoreConfirmTitle`, the copy's `backupWhen` as the
  subtitle, `AppIcons.warning` in `AppTone.warning`, and a `FormFooter` whose primary is «استرجاع نسخة» and whose
  secondary is «إلغاء». The body is `restoreConfirmBody`; with `pending` the red `restorePendingWarning` follows it,
  `AppSpacing.s8` below (D8: a restore deletes rows no copy holds).
- The question (D7) is `backupFoundTitle` with `AppIcons.backup` in `AppTone.info`, the body `backupFoundBody` with the
  latest copy's `backupWhen`, primary «استرجاع نسخة» and secondary «نسخ الموبايل ده».
- Body text is `TS.regular13` in `onSurfaceVariant`, as `showStockShortageSheet` writes its body; the pending warning
  is `TS.regular13` in `AppTone.danger.colors.color`. The theme sets no `textTheme` and no `fontFamily`, so a bare
  `Text` would not draw in Cairo (theming.md).

How the tests work:
- Every case opens its sheet from `launcherApp` and collects what the sheet pops in `results`, so a pop is pinned as
  one list: `[copy]`, `[true]`, `[false]`.
- The three copies are today at 14:14, yesterday at 21:05 and 7 October at 09:30, newest first; `today` is 10 October
  2026. Their titles pin `backupWhen` in both languages: «النهارده 2:14 م», «امبارح 9:05 م», «7 أكتوبر 9:30 ص» and
  «Today 2:14 PM», «Yesterday 9:05 PM», «7 October 9:30 AM».
- `expectMeetsGuidelines` runs on each open sheet in ar and en: the list's rows are 48 tall at least, and
  `FormFooter`'s xl buttons are 48.

- [ ] **Step 1: Write the failing tests**

`test/features/backup/view/widgets/backup_sheets_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/features/backup/view/widgets/backup_copies_sheet.dart';
import 'package:oil/features/backup/view/widgets/found_copies_sheet.dart';
import 'package:oil/features/backup/view/widgets/restore_confirm_sheet.dart';

import '../../../../support/backup.dart';
import '../../../../support/pump_app.dart';

final _today = DateTime(2026, 10, 10);

final _copies = [
  sampleCopy(id: 'copy-3', createdAt: DateTime(2026, 10, 10, 14, 14)),
  sampleCopy(id: 'copy-2', createdAt: DateTime(2026, 10, 9, 21, 5)),
  sampleCopy(id: 'copy-1', createdAt: DateTime(2026, 10, 7, 9, 30)),
];

const _arabic = (
  when: ['النهارده 2:14 م', 'امبارح 9:05 م', '7 أكتوبر 9:30 ص'],
  choose: 'اختار نسخة',
  confirmTitle: 'ترجّع النسخة دي؟',
  confirmBody:
      'كل بيانات المحل اللي على الموبايل ده هتتمسح وتتبدّل ببيانات النسخة دي.',
  warning: 'في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.',
  foundTitle: 'في نسخ على الحساب ده',
  foundBody:
      'آخر نسخة: النهارده 2:14 م. لو نسخت الموبايل ده، نسخه هتاخد مكان القديمة.',
  restore: 'استرجاع نسخة',
  cancel: 'إلغاء',
  thisPhone: 'نسخ الموبايل ده',
);

const _english = (
  when: ['Today 2:14 PM', 'Yesterday 9:05 PM', '7 October 9:30 AM'],
  choose: 'Choose a copy',
  confirmTitle: 'Restore this copy?',
  confirmBody:
      "All the shop's data on this phone will be replaced with this copy's.",
  warning:
      "This phone has changes that aren't backed up yet; they will be lost.",
  foundTitle: 'This account already has copies',
  foundBody:
      'Last copy: Today 2:14 PM. Backing up this phone replaces the old copies.',
  restore: 'Restore a copy',
  cancel: 'Cancel',
  thisPhone: 'Back up this phone',
);

Future<List<Object?>> _open(
  WidgetTester tester,
  Future<Object?> Function(BuildContext context) show, {
  Locale locale = AppLocales.arabic,
}) async {
  final results = <Object?>[];
  await tester.pumpWidget(
    launcherApp(
      (context) async => results.add(await show(context)),
      locale: locale,
    ),
  );
  await tester.tap(find.text('افتح'));
  await tester.pumpAndSettle();
  return results;
}

void main() {
  for (final locale in testLocales) {
    final text = locale.languageCode == 'ar' ? _arabic : _english;

    testWidgets(
      'the copies sheet lists them in order and pops the tapped one, ${locale.languageCode}',
      (tester) async {
        final results = await _open(
          tester,
          (context) =>
              showBackupCopiesSheet(context, copies: _copies, today: _today),
          locale: locale,
        );

        expect(find.text(text.choose), findsOneWidget);
        expect([
          for (final tile in tester.widgetList<AppListTile>(
            find.byType(AppListTile),
          ))
            tile.title,
        ], text.when);
        await expectMeetsGuidelines(tester);

        await tester.tap(find.text(text.when[1]));
        await tester.pumpAndSettle();

        expect(results, [_copies[1]]);
      },
    );

    testWidgets(
      'the confirmation names the copy and warns while pending, ${locale.languageCode}',
      (tester) async {
        await _open(
          tester,
          (context) => showRestoreConfirmSheet(
            context,
            _copies[1],
            today: _today,
            pending: true,
          ),
          locale: locale,
        );

        expect(find.text(text.confirmTitle), findsOneWidget);
        expect(find.text(text.when[1]), findsOneWidget);
        expect(find.text(text.confirmBody), findsOneWidget);
        expect(
          tester.widget<Text>(find.text(text.warning)).style?.color,
          AppTone.danger.colors.color,
        );
        expect(find.text(text.restore), findsOneWidget);
        expect(find.text(text.cancel), findsOneWidget);
        await expectMeetsGuidelines(tester);
      },
    );

    testWidgets('the question names the latest copy, ${locale.languageCode}', (
      tester,
    ) async {
      await _open(
        tester,
        (context) =>
            showFoundCopiesSheet(context, _copies.first, today: _today),
        locale: locale,
      );

      expect(find.text(text.foundTitle), findsOneWidget);
      expect(find.text(text.foundBody), findsOneWidget);
      expect(find.text(text.restore), findsOneWidget);
      expect(find.text(text.thisPhone), findsOneWidget);
      await expectMeetsGuidelines(tester);
    });
  }

  testWidgets('the confirmation does not warn without pending', (tester) async {
    await _open(
      tester,
      (context) => showRestoreConfirmSheet(
        context,
        _copies[1],
        today: _today,
        pending: false,
      ),
    );

    expect(find.text(_arabic.confirmBody), findsOneWidget);
    expect(find.text(_arabic.warning), findsNothing);
  });

  for (final (button, expected) in [
    (_arabic.restore, true),
    (_arabic.cancel, false),
  ]) {
    testWidgets('«$button» closes the confirmation with $expected', (
      tester,
    ) async {
      final results = await _open(
        tester,
        (context) => showRestoreConfirmSheet(
          context,
          _copies[1],
          today: _today,
          pending: false,
        ),
      );

      await tester.tap(find.text(button));
      await tester.pumpAndSettle();

      expect(results, [expected]);
    });
  }

  for (final (button, expected) in [
    (_arabic.restore, true),
    (_arabic.thisPhone, false),
  ]) {
    testWidgets('«$button» closes the question with $expected', (tester) async {
      final results = await _open(
        tester,
        (context) =>
            showFoundCopiesSheet(context, _copies.first, today: _today),
      );

      await tester.tap(find.text(button));
      await tester.pumpAndSettle();

      expect(results, [expected]);
    });
  }
}
```

- [ ] **Step 2: Run the tests to see them fail**

Run: `flutter test test/features/backup/view/widgets/backup_sheets_test.dart`
Expected: compilation fails with `Error when reading 'lib/features/backup/view/widgets/backup_copies_sheet.dart': No
such file or directory` (and the same for `found_copies_sheet.dart` and `restore_confirm_sheet.dart`), then `Method not
found: 'showBackupCopiesSheet'`, `'showRestoreConfirmSheet'` and `'showFoundCopiesSheet'`: `+0 -1: Some tests failed.`

- [ ] **Step 3: Write the wording**

`lib/features/backup/view/widgets/backup_text.dart`:

```dart
import '../../../../core/presentation/utils/relative_day.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';

String backupWhen(
  AppLocalizations l10n,
  String languageCode,
  DateTime at, {
  required DateTime today,
}) => l10n.backupDayTime(
  relativeDay(l10n, languageCode, at, today: today),
  AppFormat.time(at, languageCode),
);
```

- [ ] **Step 4: Write the three sheets**

`lib/features/backup/view/widgets/backup_copies_sheet.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/divided_list.dart';
import '../../model/backup_copy.dart';
import 'backup_text.dart';

Future<BackupCopy?> showBackupCopiesSheet(
  BuildContext context, {
  required List<BackupCopy> copies,
  required DateTime today,
}) {
  final l10n = context.l10n;
  final languageCode = context.locale;
  return showAppBottomSheet<BackupCopy>(
    context: context,
    builder: (sheetContext) => AppBottomSheet(
      title: l10n.backupChoose,
      icon: AppIcons.restore,
      child: DividedList(
        children: [
          for (final copy in copies)
            AppListTile(
              title: backupWhen(
                l10n,
                languageCode,
                copy.createdAt,
                today: today,
              ),
              onTap: () => Navigator.of(sheetContext).pop(copy),
            ),
        ],
      ),
    ),
  );
}
```

`lib/features/backup/view/widgets/restore_confirm_sheet.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../model/backup_copy.dart';
import 'backup_text.dart';

Future<bool?> showRestoreConfirmSheet(
  BuildContext context,
  BackupCopy copy, {
  required DateTime today,
  required bool pending,
}) {
  final l10n = context.l10n;
  return showAppBottomSheet<bool>(
    context: context,
    builder: (sheetContext) => AppBottomSheet(
      title: l10n.restoreConfirmTitle,
      subtitle: backupWhen(l10n, context.locale, copy.createdAt, today: today),
      icon: AppIcons.warning,
      tone: AppTone.warning,
      footer: FormFooter(
        decorated: false,
        onPrimary: () => Navigator.of(sheetContext).pop(true),
        primaryLabel: l10n.backupRestore,
        onSecondary: () => Navigator.of(sheetContext).pop(false),
        secondaryLabel: l10n.cancel,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s8,
        children: [
          Text(
            l10n.restoreConfirmBody,
            style: TS.regular13.copyWith(
              color: sheetContext.colorScheme.onSurfaceVariant,
            ),
          ),
          if (pending)
            Text(
              l10n.restorePendingWarning,
              style: TS.regular13.copyWith(color: AppTone.danger.colors.color),
            ),
        ],
      ),
    ),
  );
}
```

`lib/features/backup/view/widgets/found_copies_sheet.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../model/backup_copy.dart';
import 'backup_text.dart';

Future<bool?> showFoundCopiesSheet(
  BuildContext context,
  BackupCopy latest, {
  required DateTime today,
}) {
  final l10n = context.l10n;
  final when = backupWhen(l10n, context.locale, latest.createdAt, today: today);
  return showAppBottomSheet<bool>(
    context: context,
    builder: (sheetContext) => AppBottomSheet(
      title: l10n.backupFoundTitle,
      icon: AppIcons.backup,
      tone: AppTone.info,
      footer: FormFooter(
        decorated: false,
        onPrimary: () => Navigator.of(sheetContext).pop(true),
        primaryLabel: l10n.backupRestore,
        onSecondary: () => Navigator.of(sheetContext).pop(false),
        secondaryLabel: l10n.backupThisPhone,
      ),
      child: Text(
        l10n.backupFoundBody(when),
        style: TS.regular13.copyWith(
          color: sheetContext.colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}
```

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/backup/view/widgets/backup_sheets_test.dart`
Expected: `+11: All tests passed!` (three per language, the confirmation without `pending`, and its two buttons and
the question's two).

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1253: All tests passed!` (1242 after Task 8, and these 11). No sheet is on a screen yet, so no other test
changes.

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/backup/view test/features/backup/view
git add lib/features/backup/view/widgets/backup_text.dart lib/features/backup/view/widgets/backup_copies_sheet.dart lib/features/backup/view/widgets/restore_confirm_sheet.dart lib/features/backup/view/widgets/found_copies_sheet.dart test/features/backup/view/widgets/backup_sheets_test.dart
git commit -m "Add the backup wording and its three sheets" -m "backupWhen words a copy's time as «النهارده 2:14 م», relativeDay then AppFormat.time. showBackupCopiesSheet lists the copies in the order Drive returns them, newest first, and pops the tapped one. showRestoreConfirmSheet names the copy, says this phone's data will be replaced, and while changes are pending warns in red that they will be lost; «استرجاع نسخة» pops true and «إلغاء» false. showFoundCopiesSheet tells a new install that the account already has copies, names the latest, and pops true for «استرجاع نسخة» and false for «نسخ الموبايل ده». 09's backup card opens them next." -m "Refs #24" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 10: The backup card (09)

**Files:**
- Create: `lib/features/backup/view/widgets/backup_card.dart`
- Test: `test/features/backup/view/widgets/backup_card_test.dart` (new)

No strings change in Task 10, and `test/support/backup.dart` is used as Task 7 leaves it. The card is on no screen
until Task 11 puts it on 09.

**Interfaces:**
- Consumes: `BackupCubit` (`backUp()`, `chooseCopy()`, `restoreInstead()`, `backUpOver()`, `restore(BackupCopy)`,
  `cancelRestore()`), `BackupState` (`today`, `lastBackupAt`, `linked`, `pending`, `health`, `status`, `failure`,
  `copies`, `isBusy`; `const BackupState({required this.today, this.lastBackupAt, this.linked = false, this.pending =
  false, this.health = BackupHealth.ok, this.status = BackupStatus.idle, this.failure, this.copies = const []})`),
  `BackupStatus` and `BackupHealth` (Task 7); `CancelledFailure`, and `Failure.localized` mapping `NetworkFailure` to
  `networkError` and `UnauthorizedFailure` to `googleAccountError` (Task 3); `backupTitle`, `backupLast(when)`,
  `backupNever`, `backupRunning`, `backupRestoring`, `backupWaiting`, `backupFailedLine`, `backupNote`, `backupNow`,
  `backupRestore`, `backupDone`, `backupRestored` and `backupNoCopies` (Task 2), and `genericError`; `backupWhen`,
  `showFoundCopiesSheet`, `showBackupCopiesSheet` and `showRestoreConfirmSheet` (Task 9); the kit's `SectionCard`,
  `CustomElevatedButton` and `CustomSnackBar`; `AppIcons.backup`, `AppIcons.restore`; `AppTone`, `AppSpacing`,
  `TS.bold15`, `TS.medium12`, `TS.regular12`; in `test/support/backup.dart`, `sampleCopy(…)` (Task 5) and
  `FakeBackupCubit(BackupState initialState)` with `calls` (each intent's name, in order), `restored` (`restore`'s
  copies) and `push(state)` (Task 7); `testApp`, `loadAppFonts`, `expectMeetsGuidelines` and `settleSnackBar`.
- Produces: `class BackupCard extends StatelessWidget` with `const BackupCard({super.key})`. It reads the
  `BackupCubit` that `OilApp` provides (Task 8), so Task 11's router passes `const BackupCard()` with no
  `BlocProvider`.

Layout (spec D8, "The card and sheets"):
- A `BlocListener` on status changes, then a `BlocBuilder` whose `buildWhen` passes anything but a change of `copies`
  or `failure` alone: `today`, `lastBackupAt`, `linked`, `pending`, `health`, `status`. It hands the state to the
  private `_BackupBody` (state-management-patterns.md, "Rebuild scoping").
- `SectionCard` over a stretched `Column` spaced `s8`. The header is a `Row` spaced `s10`, centred: `AppIcons.backup`
  at 22 in `AppTone.success.colors.color` in every state, as drawn, and an `Expanded` column of the title over the
  status line. The title is `TS.bold15` in `onSurface` inside `Semantics(header: true)`, with no `maxLines`, so 2×
  text wraps «Google Drive» onto a second line instead of cutting it. The footnote `backupNote` is `TS.regular12` in
  `onSurfaceVariant`. Then a `Row` spaced `s12` of two `Expanded` buttons: «نسخ دلوقتي» (`tonal`, `AppTone.info`,
  `AppIcons.backup`) and «استرجاع نسخة» (`ghost`, `AppIcons.restore`). At 320 dp or 2× a label wraps inside its
  equal button.
- The status line, `TS.medium12`, first match wins: `checking`, `backingUp` or `autoBackingUp` → «بيتنسخ دلوقتي…»
  and `restoring` → «بيسترجع النسخة…», both `onSurfaceVariant`; `health` offline with `pending` →
  «هيتنسخ أول ما النت يرجع» in `AppTone.warning.colors.color`; `health` failed → «آخر محاولة نسخ ما نجحتش» in
  `AppTone.danger.colors.color`; a `lastBackupAt` → «آخر نسخة: {backupWhen}» in `AppTone.success.colors.color`;
  else «لسه ما اتعملتش نسخة» in `onSurfaceVariant`. Offline with nothing pending shows the last backup: there is
  nothing to wait for.
- `isBusy` disables both buttons. Only a tapped run spins its own button: `checking`, `found` or `backingUp` spins
  «نسخ دلوقتي»; `listing`, `choosing` or `restoring` spins «استرجاع نسخة»; `autoBackingUp` spins neither and shows
  only the line.
- The listener: `backedUp` → `showSuccess(backupDone)`; `restored` → `showSuccess(backupRestored)`; `failed` →
  `showError(failure.localized(l10n))`, except a `CancelledFailure`, which says nothing (the real Cubit ends a cancel
  `idle`, so this guards a fake or a later change); `found` → `showFoundCopiesSheet` with `copies.first`, the newest,
  then `true` → `restoreInstead()`, `false` → `backUpOver()`, null → `cancelRestore()`; `choosing` with no copies →
  `showError(backupNoCopies)` and `cancelRestore()`; else `showBackupCopiesSheet`, then `showRestoreConfirmSheet` for
  the pick with the state's `pending`; `true` → `restore(copy)`, anything else, a dismissed list or a card unmounted
  while the list was open → `cancelRestore()`. Each chain reads the Cubit before its first `await`, so the answer
  reaches it whatever happens to the card. `cancelRestore()` returns the Cubit to `idle`, so an equal `found` or
  `choosing` opens the sheets again (state-management-patterns.md, "Confirm-then-continue").

How the tests work:
- `pump` sets the surface to `width` × 900 at 1 dp per pixel and provides a `FakeBackupCubit` built with the case's
  state above `testApp`. `_state` fills `today` with 10 October 2026 and `linked` with true.
- The fake records intents and never emits: after a sheet's answer the card stays in `found` or `choosing`, so each
  chain runs once and `calls` holds exactly the answer.
- `_settle` pumps ten 100 ms frames instead of `pumpAndSettle`, for two reasons. `pumpAndSettle` never returns while a
  button shows the kit's indeterminate spinner, and `found`, `choosing` and `restoring` show one under every sheet.
  And a bare `pump()` right after `push` draws the previous state unless a frame was already scheduled:
  `AutomatedTestWidgetsFlutterBinding.pump` checks `hasScheduledFrame` before it flushes the microtask that delivers
  the emit to the `BlocBuilder`, while `pump(duration)` elapses the fake clock first, which flushes it. One second
  covers a sheet's enter and exit transitions. The no-copies case pushes `idle` before `settleSnackBar`, which settles,
  because the fake stays in `choosing`.
- A dismissal taps the barrier at (200, 20), above every sheet on the 900-tall surface.
- Colours are compared exactly: `AppTone.<tone>.colors.color` and `lightColorScheme.onSurfaceVariant`.
- «the line follows a change that keeps the status» pins `buildWhen`: with `status` idle throughout, moving `today`
  turns «النهارده» into «امبارح», `pending` alone turns the line amber and `health` alone turns it red.
- The busy cases tap both disabled buttons with `warnIfMissed: false` and expect no call.
- At 320 dp the title is one line at 1× and two at 2×: its height is `TS.bold15`'s line (15 × 1.47) times the scale
  times the lines, within 1 dp (measured 22.0 and 88.0), and `didExceedMaxLines` is false. Both buttons stay one
  width (124 dp each), and no overflow is reported.
- `expectMeetsGuidelines` runs at 412 dp in both languages: the buttons are 40 tall inside the theme's padded 48 tap
  targets.

- [ ] **Step 1: Write the failing tests**

`test/features/backup/view/widgets/backup_card_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/app/theme/color_scheme.dart';
import 'package:oil/app/theme/typography_styles.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/widgets/app_bottom_sheet.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';
import 'package:oil/features/backup/model/backup_copy.dart';
import 'package:oil/features/backup/view/widgets/backup_card.dart';
import 'package:oil/features/backup/view_model/backup_cubit.dart';
import 'package:oil/features/backup/view_model/backup_state.dart';

import '../../../../support/backup.dart';
import '../../../../support/pump_app.dart';

final _today = DateTime(2026, 10, 10);
final _copies = [
  sampleCopy(id: 'copy-2', createdAt: DateTime(2026, 10, 10, 14, 14)),
  sampleCopy(id: 'copy-1', createdAt: DateTime(2026, 10, 9, 21, 5)),
];

final _buttons = find.byType(CustomElevatedButton);
final _headerIcon = find.byWidgetPredicate(
  (widget) =>
      widget is Icon && widget.icon == AppIcons.backup && widget.size == 22,
);

Finder _inSheet(String text) =>
    find.descendant(of: find.byType(AppBottomSheet), matching: find.text(text));

Future<void> _settle(WidgetTester tester) async {
  for (var frame = 0; frame < 10; frame++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

BackupState _state({
  DateTime? today,
  BackupStatus status = BackupStatus.idle,
  DateTime? lastBackupAt,
  bool pending = false,
  BackupHealth health = BackupHealth.ok,
  Failure? failure,
  List<BackupCopy> copies = const [],
}) => BackupState(
  today: today ?? _today,
  lastBackupAt: lastBackupAt,
  linked: true,
  pending: pending,
  health: health,
  status: status,
  failure: failure,
  copies: copies,
);

void main() {
  setUpAll(loadAppFonts);

  Future<FakeBackupCubit> pump(
    WidgetTester tester, {
    BackupState? state,
    double width = 412,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = FakeBackupCubit(state ?? _state());
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider<BackupCubit>.value(
        value: cubit,
        child: testApp(
          const BackupCard(),
          locale: locale,
          textScale: textScale,
        ),
      ),
    );
    return cubit;
  }

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style?.color;

  for (final (locale, title, note, now, restore, last) in [
    (
      AppLocales.arabic,
      'النسخ الاحتياطي · Google Drive',
      'بيحتفظ بآخر 3 نسخ · بيكمل لوحده أول ما النت يرجع',
      'نسخ دلوقتي',
      'استرجاع نسخة',
      'آخر نسخة: النهارده 2:14 م',
    ),
    (
      AppLocales.english,
      'Backup · Google Drive',
      'Keeps the last 3 copies · resumes on its own when the internet is back',
      'Back up now',
      'Restore a copy',
      'Last backup: Today 2:14 PM',
    ),
  ]) {
    testWidgets(
      'shows the header, the line, the note and both buttons, ${locale.languageCode}',
      (tester) async {
        await pump(
          tester,
          state: _state(lastBackupAt: DateTime(2026, 10, 10, 14, 14)),
          locale: locale,
        );

        expect(
          tester.getSemantics(find.text(title)),
          isSemantics(label: title, isHeader: true),
        );
        expect(colorOf(tester, last), AppTone.success.colors.color);
        expect(find.text(note), findsOneWidget);
        final [backUp, choose] = tester
            .widgetList<CustomElevatedButton>(_buttons)
            .toList();
        expect((backUp.child as Text).data, now);
        expect(backUp.variant, ButtonVariant.tonal);
        expect(backUp.tone, AppTone.info);
        expect(backUp.icon, AppIcons.backup);
        expect((choose.child as Text).data, restore);
        expect(choose.variant, ButtonVariant.ghost);
        expect(choose.icon, AppIcons.restore);
        await expectMeetsGuidelines(tester);
      },
    );
  }

  for (final (name, state, line, color) in [
    (
      'never',
      _state(),
      'لسه ما اتعملتش نسخة',
      lightColorScheme.onSurfaceVariant,
    ),
    (
      'today',
      _state(lastBackupAt: DateTime(2026, 10, 10, 14, 14)),
      'آخر نسخة: النهارده 2:14 م',
      AppTone.success.colors.color,
    ),
    (
      'yesterday',
      _state(lastBackupAt: DateTime(2026, 10, 9, 21, 5)),
      'آخر نسخة: امبارح 9:05 م',
      AppTone.success.colors.color,
    ),
    (
      'checking',
      _state(status: BackupStatus.checking),
      'بيتنسخ دلوقتي…',
      lightColorScheme.onSurfaceVariant,
    ),
    (
      'backing up',
      _state(
        status: BackupStatus.backingUp,
        lastBackupAt: DateTime(2026, 10, 9, 21, 5),
      ),
      'بيتنسخ دلوقتي…',
      lightColorScheme.onSurfaceVariant,
    ),
    (
      'automatic',
      _state(
        status: BackupStatus.autoBackingUp,
        pending: true,
        health: BackupHealth.offline,
      ),
      'بيتنسخ دلوقتي…',
      lightColorScheme.onSurfaceVariant,
    ),
    (
      'restoring',
      _state(status: BackupStatus.restoring, health: BackupHealth.failed),
      'بيسترجع النسخة…',
      lightColorScheme.onSurfaceVariant,
    ),
    (
      'offline and pending',
      _state(
        lastBackupAt: DateTime(2026, 10, 9, 21, 5),
        pending: true,
        health: BackupHealth.offline,
      ),
      'هيتنسخ أول ما النت يرجع',
      AppTone.warning.colors.color,
    ),
    (
      'offline with nothing pending',
      _state(
        lastBackupAt: DateTime(2026, 10, 9, 21, 5),
        health: BackupHealth.offline,
      ),
      'آخر نسخة: امبارح 9:05 م',
      AppTone.success.colors.color,
    ),
    (
      'failed',
      _state(
        lastBackupAt: DateTime(2026, 10, 9, 21, 5),
        pending: true,
        health: BackupHealth.failed,
      ),
      'آخر محاولة نسخ ما نجحتش',
      AppTone.danger.colors.color,
    ),
  ]) {
    testWidgets('the line when $name: «$line»', (tester) async {
      await pump(tester, state: state);

      expect(colorOf(tester, line), color);
      expect(
        tester.widget<Icon>(_headerIcon).color,
        AppTone.success.colors.color,
      );
    });
  }

  testWidgets('the line follows a change that keeps the status', (
    tester,
  ) async {
    final cubit = await pump(tester);
    final last = DateTime(2026, 10, 10, 14, 14);
    final tomorrow = DateTime(2026, 10, 11);

    cubit.push(_state(lastBackupAt: last));
    await _settle(tester);
    expect(find.text('آخر نسخة: النهارده 2:14 م'), findsOneWidget);

    cubit.push(_state(today: tomorrow, lastBackupAt: last));
    await _settle(tester);
    expect(find.text('آخر نسخة: امبارح 2:14 م'), findsOneWidget);

    cubit.push(
      _state(today: tomorrow, lastBackupAt: last, health: BackupHealth.offline),
    );
    await _settle(tester);
    expect(find.text('آخر نسخة: امبارح 2:14 م'), findsOneWidget);

    cubit.push(
      _state(
        today: tomorrow,
        lastBackupAt: last,
        health: BackupHealth.offline,
        pending: true,
      ),
    );
    await _settle(tester);
    expect(find.text('هيتنسخ أول ما النت يرجع'), findsOneWidget);

    cubit.push(
      _state(
        today: tomorrow,
        lastBackupAt: last,
        health: BackupHealth.failed,
        pending: true,
      ),
    );
    await _settle(tester);
    expect(find.text('آخر محاولة نسخ ما نجحتش'), findsOneWidget);
  });

  testWidgets('the buttons back up and choose a copy', (tester) async {
    final cubit = await pump(tester);

    await tester.tap(find.text('نسخ دلوقتي'));
    await tester.tap(find.text('استرجاع نسخة'));

    expect(cubit.calls, ['backUp', 'chooseCopy']);
  });

  for (final (status, spinning) in [
    (BackupStatus.checking, [true, false]),
    (BackupStatus.backingUp, [true, false]),
    (BackupStatus.found, [true, false]),
    (BackupStatus.listing, [false, true]),
    (BackupStatus.choosing, [false, true]),
    (BackupStatus.restoring, [false, true]),
    (BackupStatus.autoBackingUp, [false, false]),
  ]) {
    testWidgets('${status.name} disables both and spins $spinning', (
      tester,
    ) async {
      final cubit = await pump(
        tester,
        state: _state(status: status, copies: _copies),
      );

      final buttons = tester.widgetList<CustomElevatedButton>(_buttons);
      expect([
        for (final button in buttons) button.onPressed,
      ], everyElement(isNull));
      expect([for (final button in buttons) button.isLoading], spinning);

      await tester.tap(_buttons.first, warnIfMissed: false);
      await tester.tap(_buttons.last, warnIfMissed: false);
      expect(cubit.calls, isEmpty);
    });
  }

  for (final (name, state, message) in [
    (
      'backed up',
      _state(status: BackupStatus.backedUp),
      'اتعملت نسخة احتياطية',
    ),
    ('restored', _state(status: BackupStatus.restored), 'اترجعت النسخة'),
    (
      'failed offline',
      _state(status: BackupStatus.failed, failure: const NetworkFailure('x')),
      'مفيش نت، اتأكد من الاتصال وحاول تاني',
    ),
    (
      'failed authorization',
      _state(
        status: BackupStatus.failed,
        failure: const UnauthorizedFailure('x'),
      ),
      'ما قدرناش نوصل لحساب جوجل، حاول تاني',
    ),
  ]) {
    testWidgets('$name shows «$message»', (tester) async {
      final cubit = await pump(tester);

      cubit.push(state);
      await _settle(tester);

      expect(find.text(message), findsOneWidget);
      await settleSnackBar(tester);
    });
  }

  testWidgets('a cancelled failure says nothing', (tester) async {
    final cubit = await pump(tester);

    cubit.push(
      _state(status: BackupStatus.failed, failure: const CancelledFailure('x')),
    );
    await _settle(tester);

    expect(find.byIcon(AppIcons.error), findsNothing);
    expect(find.byIcon(AppIcons.success), findsNothing);
  });

  for (final (name, answer, call) in [
    (
      'restoring instead',
      (WidgetTester tester) => tester.tap(_inSheet('استرجاع نسخة')),
      'restoreInstead',
    ),
    (
      'backing this phone up',
      (WidgetTester tester) => tester.tap(_inSheet('نسخ الموبايل ده')),
      'backUpOver',
    ),
    (
      'dismissing',
      (WidgetTester tester) => tester.tapAt(const Offset(200, 20)),
      'cancelRestore',
    ),
  ]) {
    testWidgets('found asks with the latest copy; $name calls $call', (
      tester,
    ) async {
      final cubit = await pump(tester);

      cubit.push(_state(status: BackupStatus.found, copies: _copies));
      await _settle(tester);

      expect(
        _inSheet(
          'آخر نسخة: النهارده 2:14 م. لو نسخت الموبايل ده، نسخه هتاخد مكان القديمة.',
        ),
        findsOneWidget,
      );

      await answer(tester);
      await _settle(tester);

      expect(cubit.calls, [call]);
      expect(find.byType(AppBottomSheet), findsNothing);
    });
  }

  testWidgets('choosing lists the copies, confirms and restores the pick', (
    tester,
  ) async {
    final cubit = await pump(tester);

    cubit.push(
      _state(status: BackupStatus.choosing, copies: _copies, pending: true),
    );
    await _settle(tester);
    expect(_inSheet('النهارده 2:14 م'), findsOneWidget);

    await tester.tap(_inSheet('امبارح 9:05 م'));
    await _settle(tester);
    expect(_inSheet('ترجّع النسخة دي؟'), findsOneWidget);
    expect(
      _inSheet('في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.'),
      findsOneWidget,
    );

    await tester.tap(_inSheet('استرجاع نسخة'));
    await _settle(tester);

    expect(cubit.calls, ['restore']);
    expect(cubit.restored, [_copies[1]]);
  });

  testWidgets('a cancelled confirmation cancels the restore', (tester) async {
    final cubit = await pump(tester);

    cubit.push(_state(status: BackupStatus.choosing, copies: _copies));
    await _settle(tester);
    await tester.tap(_inSheet('النهارده 2:14 م'));
    await _settle(tester);
    expect(
      _inSheet('في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.'),
      findsNothing,
    );

    await tester.tap(_inSheet('إلغاء'));
    await _settle(tester);

    expect(cubit.calls, ['cancelRestore']);
  });

  testWidgets('a dismissed list cancels the restore', (tester) async {
    final cubit = await pump(tester);

    cubit.push(_state(status: BackupStatus.choosing, copies: _copies));
    await _settle(tester);
    await tester.tapAt(const Offset(200, 20));
    await _settle(tester);

    expect(cubit.calls, ['cancelRestore']);
    expect(find.byType(AppBottomSheet), findsNothing);
  });

  testWidgets('choosing with no copies says so and cancels', (tester) async {
    final cubit = await pump(tester);

    cubit.push(_state(status: BackupStatus.choosing));
    await _settle(tester);

    expect(find.text('مفيش نسخ على حساب جوجل ده'), findsOneWidget);
    expect(find.byType(AppBottomSheet), findsNothing);
    expect(cubit.calls, ['cancelRestore']);
    cubit.push(_state());
    await settleSnackBar(tester);
  });

  for (final (locale, title) in [
    (AppLocales.arabic, 'النسخ الاحتياطي · Google Drive'),
    (AppLocales.english, 'Backup · Google Drive'),
  ]) {
    for (final (textScale, lines) in [(1.0, 1), (2.0, 2)]) {
      testWidgets(
        '${locale.languageCode} at 320 wide and ${textScale}x fits, a $lines-line title',
        (tester) async {
          await pump(
            tester,
            state: _state(lastBackupAt: DateTime(2026, 10, 9, 21, 5)),
            width: 320,
            locale: locale,
            textScale: textScale,
          );

          expect(tester.takeException(), isNull);
          expect(
            tester
                .renderObject<RenderParagraph>(find.text(title))
                .didExceedMaxLines,
            isFalse,
          );
          expect(
            tester.getSize(find.text(title)).height,
            closeTo(
              TS.bold15.fontSize! * TS.bold15.height! * textScale * lines,
              1,
            ),
          );
          expect(
            tester.getSize(_buttons.first).width,
            tester.getSize(_buttons.last).width,
          );
        },
      );
    }
  }
}
```

- [ ] **Step 2: Run the tests to see them fail**

Run: `flutter test test/features/backup/view/widgets/backup_card_test.dart`
Expected: compilation fails with `Error when reading 'lib/features/backup/view/widgets/backup_card.dart': No such
file or directory` and `Couldn't find constructor 'BackupCard'`: `+0 -1: Some tests failed.`

- [ ] **Step 3: Write the card**

`lib/features/backup/view/widgets/backup_card.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/widgets/custom_elevated_button.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/section_card.dart';
import '../../view_model/backup_cubit.dart';
import '../../view_model/backup_state.dart';
import 'backup_copies_sheet.dart';
import 'backup_text.dart';
import 'found_copies_sheet.dart';
import 'restore_confirm_sheet.dart';

const _backUpRuns = {
  BackupStatus.checking,
  BackupStatus.found,
  BackupStatus.backingUp,
};

const _restoreRuns = {
  BackupStatus.listing,
  BackupStatus.choosing,
  BackupStatus.restoring,
};

class BackupCard extends StatelessWidget {
  const BackupCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<BackupCubit, BackupState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        final l10n = context.l10n;
        switch (state.status) {
          case BackupStatus.backedUp:
            CustomSnackBar.showSuccess(context, message: l10n.backupDone);
          case BackupStatus.restored:
            CustomSnackBar.showSuccess(context, message: l10n.backupRestored);
          case BackupStatus.failed when state.failure is! CancelledFailure:
            CustomSnackBar.showError(
              context,
              message: state.failure?.localized(l10n) ?? l10n.genericError,
            );
          case BackupStatus.found:
            _answerFound(context, state);
          case BackupStatus.choosing:
            _chooseCopy(context, state);
          default:
            break;
        }
      },
      child: BlocBuilder<BackupCubit, BackupState>(
        buildWhen: (previous, current) =>
            previous.today != current.today ||
            previous.lastBackupAt != current.lastBackupAt ||
            previous.linked != current.linked ||
            previous.pending != current.pending ||
            previous.health != current.health ||
            previous.status != current.status,
        builder: (context, state) => _BackupBody(state: state),
      ),
    );
  }

  Future<void> _answerFound(BuildContext context, BackupState state) async {
    final cubit = context.read<BackupCubit>();
    final answer = await showFoundCopiesSheet(
      context,
      state.copies.first,
      today: state.today,
    );
    switch (answer) {
      case true:
        cubit.restoreInstead();
      case false:
        cubit.backUpOver();
      case null:
        cubit.cancelRestore();
    }
  }

  Future<void> _chooseCopy(BuildContext context, BackupState state) async {
    final cubit = context.read<BackupCubit>();
    if (state.copies.isEmpty) {
      CustomSnackBar.showError(context, message: context.l10n.backupNoCopies);
      cubit.cancelRestore();
      return;
    }
    final copy = await showBackupCopiesSheet(
      context,
      copies: state.copies,
      today: state.today,
    );
    if (copy == null || !context.mounted) {
      cubit.cancelRestore();
      return;
    }
    final confirmed = await showRestoreConfirmSheet(
      context,
      copy,
      today: state.today,
      pending: state.pending,
    );
    if (confirmed == true) {
      cubit.restore(copy);
    } else {
      cubit.cancelRestore();
    }
  }
}

class _BackupBody extends StatelessWidget {
  final BackupState state;

  const _BackupBody({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final (line, lineColor) = switch (state) {
      BackupState(
        status: BackupStatus.checking ||
            BackupStatus.backingUp ||
            BackupStatus.autoBackingUp,
      ) =>
        (l10n.backupRunning, scheme.onSurfaceVariant),
      BackupState(status: BackupStatus.restoring) => (
        l10n.backupRestoring,
        scheme.onSurfaceVariant,
      ),
      BackupState(health: BackupHealth.offline, pending: true) => (
        l10n.backupWaiting,
        AppTone.warning.colors.color,
      ),
      BackupState(health: BackupHealth.failed) => (
        l10n.backupFailedLine,
        AppTone.danger.colors.color,
      ),
      BackupState(:final lastBackupAt?) => (
        l10n.backupLast(
          backupWhen(l10n, context.locale, lastBackupAt, today: state.today),
        ),
        AppTone.success.colors.color,
      ),
      _ => (l10n.backupNever, scheme.onSurfaceVariant),
    };
    final busy = state.isBusy;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s8,
        children: [
          Row(
            spacing: AppSpacing.s10,
            children: [
              Icon(
                AppIcons.backup,
                size: 22,
                color: AppTone.success.colors.color,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        l10n.backupTitle,
                        style: TS.bold15.copyWith(color: scheme.onSurface),
                      ),
                    ),
                    Text(line, style: TS.medium12.copyWith(color: lineColor)),
                  ],
                ),
              ),
            ],
          ),
          Text(
            l10n.backupNote,
            style: TS.regular12.copyWith(color: scheme.onSurfaceVariant),
          ),
          Row(
            spacing: AppSpacing.s12,
            children: [
              Expanded(
                child: CustomElevatedButton(
                  variant: ButtonVariant.tonal,
                  tone: AppTone.info,
                  icon: AppIcons.backup,
                  isLoading: _backUpRuns.contains(state.status),
                  onPressed: busy
                      ? null
                      : () => context.read<BackupCubit>().backUp(),
                  child: Text(l10n.backupNow),
                ),
              ),
              Expanded(
                child: CustomElevatedButton(
                  variant: ButtonVariant.ghost,
                  icon: AppIcons.restore,
                  isLoading: _restoreRuns.contains(state.status),
                  onPressed: busy
                      ? null
                      : () => context.read<BackupCubit>().chooseCopy(),
                  child: Text(l10n.backupRestore),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Run the tests to see them pass**

Run: `flutter test test/features/backup/view/widgets/backup_card_test.dart`
Expected: `+37: All tests passed!` (the header and buttons in two languages, ten status lines, the line following
`today`, `pending` and `health`, the taps, seven busy states, four outcomes and the cancel, the question's three
answers, the restore chain, its cancelled confirmation and dismissed list, no copies, and four 320 dp cases).

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1290: All tests passed!` (1253 after Task 9, and these 37). `BackupCard` is on no screen yet, so no other
test changes.

- [ ] **Step 5: Format and commit**

```bash
dart format lib/features/backup/view test/features/backup/view
git add lib/features/backup/view/widgets/backup_card.dart test/features/backup/view/widgets/backup_card_test.dart
git commit -m "Add 09's backup card: back up now, restore a copy and the status line" -m "BackupCard draws «النسخ الاحتياطي · Google Drive» with the green backup icon, a status line, the footnote and two equal buttons, «نسخ دلوقتي» tonal info and «استرجاع نسخة» ghost. The line reads, first match first: a run, a restore, amber «هيتنسخ أول ما النت يرجع» while offline with changes pending, red after a failed attempt, green «آخر نسخة: النهارده 2:14 م», else «لسه ما اتعملتش نسخة». While BackupCubit is busy both buttons are disabled and only a tapped run spins its own; an automatic run spins neither. A tap's outcome is a snackbar and a cancelled one says nothing. found opens the question (restore instead, back this phone up, or cancel); choosing opens the copies, then the confirmation, and ends in restore(copy) or cancelRestore(); no copies says «مفيش نسخ على حساب جوجل ده». The tests pump in timed frames because the spinner never lets pumpAndSettle return." -m "Refs #24" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 11: 09's `extraCards` and the router

**Files:**
- Modify: `lib/features/settings/view/settings_view.dart`, `lib/app/routes/app_router.dart`
- Test: `test/features/settings/view/settings_view_test.dart`, `test/app/routes/app_router_test.dart` (both updated)

No strings change in Task 11: the card's «النسخ الاحتياطي · Google Drive» and «لسه ما اتعملتش نسخة» are Task 2's. No
earlier task edits these four files, so every "replace" below matches them as they are at the start of the branch.

**Interfaces:**
- Consumes: `BackupCard` with `const BackupCard({super.key})` (`lib/features/backup/view/widgets/backup_card.dart`,
  Task 10), which reads the `BackupCubit` above it and draws «لسه ما اتعملتش نسخة» with no last backup (spec D8);
  `BackupCubit`, registered by `initBackup()` last in `initializeDependencies` as a lazy singleton started by its
  registration (Task 8), so `initTestDependencies()` provides one that starts unlinked and never reaches Google or
  connectivity (spec Testing); `l10n.backupTitle` and `l10n.backupNever` (Task 2); `ExportCard`, `ExportCubit`,
  `mockShare` and `settleShare` (issue #22); `app_router_test.dart`'s `pumpRouter`, which provides `sl<LocaleCubit>()`
  and `sl<SettingsCubit>()`; `testApp`, `navLabel` and `initTestDependencies`.
- Produces: `class SettingsView extends StatelessWidget` with `final List<Widget> extraCards;` and
  `const SettingsView({super.key, this.extraCards = const []})`, replacing `extraCard`; the settings branch builds
  `SettingsView(extraCards: [const BackupCard(), BlocProvider(create: (_) => sl<ExportCubit>(), child: const
  ExportCard())])`. Task 12's home reads the same app-scoped `BackupCubit`; Task 13 documents both.

How it behaves (spec D1, "Base"):
- `_SettingsBody` draws each of `extraCards` in order after the preferences card, each `AppSpacing.s12` below the one
  before (kit D7), then the debug gallery row. `_SettingsBody` is built only for `SettingsLoaded`, as before; an empty
  list adds nothing. The list is required on the private body and defaults to `const []` on the public view.
- Settings stays a leaf: the router is the one place that names both cards. `BackupCard` needs no `BlocProvider`, since
  it reads the app-scoped Cubit `OilApp` provides (Task 8); `ExportCard` keeps its own `BlocProvider`, which creates
  `ExportCubit` when the card first reads it.

How the tests work:
- `settings_view_test`'s `pump` takes `extraCards` and passes it through. The order test gives it two keyed 40 dp
  `SizedBox`es, not the real cards, so settings' tests never mount backup or export. It pins "only while loaded"
  (neither under `SettingsLoading`, both after a push) and the order: the first card's top is the preferences card's
  bottom plus `s12`, the second's top the first's bottom plus `s12`, and the gallery row's top the second's bottom plus
  `s12`. The empty case keeps three `DividedList`s and the gallery row `s12` under the preferences card.
- `pumpRouter` provides `sl<BackupCubit>()` beside the other two app-scoped Cubits, as `OilApp` does. Without it,
  opening 09 throws `ProviderNotFoundException` from `BackupCard`.
- 'the settings tab reads the database' finds the backup card's title and its «لسه ما اتعملتش نسخة» line (the real
  Cubit, unlinked, with no last backup), and pins `BackupCard` above `ExportCard` by their rects. The backup card
  pushes the export card out of the default 800 × 600 viewport (measured with Task 10's card: the list's viewport
  ends at 528, the backup card spans 366–516 and the export card starts at 528), and finders skip a `ListView` child
  outside it (`Found 0 widgets with type "ExportCard"`), so «تصدير Excel» and `ExportCard` are found with
  `skipOffstage: false`; the `ListView`'s 250 dp cache extent has still built and laid them out, so `getRect` reads
  them.
- The share case scrolls to «المخزون» with `ensureVisible(find.text('المخزون', skipOffstage: false))` for the same
  reason: with the old onstage finder it fails with `Bad state: No element` (measured). 'settings opens the gallery in
  debug builds' already scrolls with `skipOffstage: false` (issue #22) and passes unchanged: the gallery row, at about
  698, stays inside the cache extent, which reaches 778.

- [ ] **Step 1: Write the failing tests**

`test/features/settings/view/settings_view_test.dart`: replace

```dart
const _extraKey = Key('extra');
```

with

```dart
const _firstKey = Key('first');
const _secondKey = Key('second');
```

and replace

```dart
    SettingsState state, {
    Widget? extraCard,
    Locale locale = AppLocales.arabic,
```

with

```dart
    SettingsState state, {
    List<Widget> extraCards = const [],
    Locale locale = AppLocales.arabic,
```

and replace

```dart
          SettingsView(extraCard: extraCard),
```

with

```dart
          SettingsView(extraCards: extraCards),
```

and replace

```dart
  testWidgets(
    'the extra card shows once settings load, between the preferences and the gallery row',
    (tester) async {
      final cubit = await pump(
        tester,
        const SettingsLoading(),
        extraCard: const SizedBox(key: _extraKey, height: 40),
      );

      expect(find.byKey(_extraKey), findsNothing);

      cubit.push(_loaded());
      await tester.pumpAndSettle();

      final card = tester.getRect(find.byKey(_extraKey));
      expect(card.top, tester.getRect(_preferences).bottom + AppSpacing.s12);
      expect(tester.getRect(_gallery).top, card.bottom + AppSpacing.s12);
    },
  );

  testWidgets('without an extra card the gallery row follows the preferences', (
    tester,
  ) async {
```

with

```dart
  testWidgets(
    'the extra cards show once settings load, in order, between the preferences and the gallery row',
    (tester) async {
      final cubit = await pump(
        tester,
        const SettingsLoading(),
        extraCards: const [
          SizedBox(key: _firstKey, height: 40),
          SizedBox(key: _secondKey, height: 40),
        ],
      );

      expect(find.byKey(_firstKey), findsNothing);
      expect(find.byKey(_secondKey), findsNothing);

      cubit.push(_loaded());
      await tester.pumpAndSettle();

      final first = tester.getRect(find.byKey(_firstKey));
      final second = tester.getRect(find.byKey(_secondKey));
      expect(first.top, tester.getRect(_preferences).bottom + AppSpacing.s12);
      expect(second.top, first.bottom + AppSpacing.s12);
      expect(tester.getRect(_gallery).top, second.bottom + AppSpacing.s12);
    },
  );

  testWidgets('without extra cards the gallery row follows the preferences', (
    tester,
  ) async {
```

`test/app/routes/app_router_test.dart`: replace

```dart
import 'package:oil/core/widgets/custom_text_input.dart';
import 'package:oil/features/debts/data/debts_local_data_source.dart';
```

with

```dart
import 'package:oil/core/widgets/custom_text_input.dart';
import 'package:oil/features/backup/view/widgets/backup_card.dart';
import 'package:oil/features/backup/view_model/backup_cubit.dart';
import 'package:oil/features/debts/data/debts_local_data_source.dart';
```

and replace

```dart
          BlocProvider.value(value: sl<SettingsCubit>()),
        ],
        child: testRouterApp(router),
```

with

```dart
          BlocProvider.value(value: sl<SettingsCubit>()),
          BlocProvider.value(value: sl<BackupCubit>()),
        ],
        child: testRouterApp(router),
```

and replace

```dart
    expect(find.byType(ExportCard), findsOneWidget);
    expect(find.text('تصدير Excel'), findsOneWidget);
  });
```

with

```dart
    expect(find.text('النسخ الاحتياطي · Google Drive'), findsOneWidget);
    expect(find.text('لسه ما اتعملتش نسخة'), findsOneWidget);
    expect(find.text('تصدير Excel', skipOffstage: false), findsOneWidget);
    expect(
      tester.getRect(find.byType(BackupCard)).bottom,
      lessThan(
        tester.getRect(find.byType(ExportCard, skipOffstage: false)).top,
      ),
    );
  });
```

and replace

```dart
    await tester.ensureVisible(find.text('المخزون'));
```

with

```dart
    await tester.ensureVisible(find.text('المخزون', skipOffstage: false));
```

`find.text('3')` in the same test still finds only the stepper's value: «بيحتفظ بآخر 3 نسخ · …» is one longer text.

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/settings/view/settings_view_test.dart test/app/routes/app_router_test.dart`
Expected:
- `settings_view_test.dart` fails to compile: `Error: No named parameter with the name 'extraCards'.`, then `The Dart
  compiler exited unexpectedly.`
- `app_router_test.dart`: 26 pass and 1 fails. 'the settings tab reads the database' fails with
  `Found 0 widgets with text "النسخ الاحتياطي · Google Drive"`: 09 has no backup card yet. The share case passes: without
  the backup card «المخزون» is on screen.
- The run ends with `+26 -2: Some tests failed.` (the settings view file's load failure counts as one).

- [ ] **Step 3: The slot takes a list** — `lib/features/settings/view/settings_view.dart`

Replace

```dart
class SettingsView extends StatelessWidget {
  final Widget? extraCard;

  const SettingsView({super.key, this.extraCard});
```

with

```dart
class SettingsView extends StatelessWidget {
  final List<Widget> extraCards;

  const SettingsView({super.key, this.extraCards = const []});
```

and replace

```dart
            SettingsLoaded(:final settings) => _SettingsBody(
              settings: settings,
              extraCard: extraCard,
            ),
```

with

```dart
            SettingsLoaded(:final settings) => _SettingsBody(
              settings: settings,
              extraCards: extraCards,
            ),
```

and replace

```dart
class _SettingsBody extends StatelessWidget {
  final ShopSettings settings;
  final Widget? extraCard;

  const _SettingsBody({required this.settings, this.extraCard});
```

with

```dart
class _SettingsBody extends StatelessWidget {
  final ShopSettings settings;
  final List<Widget> extraCards;

  const _SettingsBody({required this.settings, required this.extraCards});
```

and replace

```dart
        if (extraCard case final card?) ...[
          const SizedBox(height: AppSpacing.s12),
          card,
        ],
```

with

```dart
        for (final card in extraCards) ...[
          const SizedBox(height: AppSpacing.s12),
          card,
        ],
```

Settings still imports no other feature.

- [ ] **Step 4: The router fills it** — `lib/app/routes/app_router.dart`

Replace

```dart
import '../../core/di/dependency_injection.dart';
import '../../features/debts/view/debts_view.dart';
```

with

```dart
import '../../core/di/dependency_injection.dart';
import '../../features/backup/view/widgets/backup_card.dart';
import '../../features/debts/view/debts_view.dart';
```

and replace

```dart
            SettingsView(
              extraCard: BlocProvider(
                create: (_) => sl<ExportCubit>(),
                child: const ExportCard(),
              ),
            ),
```

with

```dart
            SettingsView(
              extraCards: [
                const BackupCard(),
                BlocProvider(
                  create: (_) => sl<ExportCubit>(),
                  child: const ExportCard(),
                ),
              ],
            ),
```

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/settings/view/settings_view_test.dart test/app/routes/app_router_test.dart`
Expected: `+47: All tests passed!` (20 settings view tests, 27 router tests; none new).

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1290: All tests passed!`, Task 10's count unchanged: Task 11 rewrites two settings view tests and one
router test and adds none.

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/settings/view/settings_view.dart lib/app/routes/app_router.dart test/features/settings/view/settings_view_test.dart test/app/routes/app_router_test.dart
git add lib/features/settings/view/settings_view.dart lib/app/routes/app_router.dart test/features/settings/view/settings_view_test.dart test/app/routes/app_router_test.dart
git commit -m "Put the backup card on the settings tab, above the export card" -m "SettingsView's optional extraCard becomes extraCards, a list drawn in order after the preferences card, 12 dp apart, and only while settings are loaded, so settings still names no other feature. The router's settings branch passes BackupCard, which reads the app-scoped BackupCubit, then ExportCard under its BlocProvider. pumpRouter provides sl<BackupCubit>() as OilApp does; the router tests find the backup card on 09 above the export card, and reach the export card and «المخزون» with skipOffstage: false, since the backup card pushes them out of the viewport." -m "Refs #24" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 12: Home's pill

**Files:**
- Create: `lib/features/home/view/widgets/backup_status_chip.dart`
- Modify: `lib/features/home/view/widgets/home_header.dart`, `lib/features/home/view/home_view.dart`
- Test: `test/features/home/view/widgets/home_header_test.dart`, `test/features/home/view/home_view_test.dart`,
  `test/app/theme/color_contrast_test.dart` (all updated)

No strings change in Task 12: «آخر نسخة {when}» is Task 2's `backupPill`, and «النهارده»/«امبارح» reach it through
`relativeDay`. No earlier task edits these six files, so every "replace" below matches them as they are at the start of
the branch. Home imports backup's `BackupCubit` and `BackupState` and nothing else from it (spec D1).

**Interfaces:**
- Consumes: `BackupCubit` and `BackupState` (Task 7): `const BackupState({required this.today, this.lastBackupAt, this.linked
  = false, this.pending = false, this.health = BackupHealth.ok, this.status = BackupStatus.idle, this.failure, this.copies
  = const []})`, so `BackupState(today: …)` alone is the unlinked state with no backup; `FakeBackupCubit(BackupState
  initialState)` with its state passed positionally, and `push(state)`, from `test/support/backup.dart` (Task 7);
  `l10n.backupPill(String when)` (Task 2); `relativeDay` (`lib/core/presentation/utils/relative_day.dart`),
  `AppFormat.time`, `AppIcons.backup`, `AppColors.blue700`, `AppRadii.pill`, `AppSpacing`, `TS.medium12`;
  `sampleToday` (Friday 25 September 2026, `test/support/debts.dart`), `FakeSettingsCubit`, `testApp`,
  `loadAppFonts` and `expectMeetsGuidelines`. `OilApp` provides the app-scoped `BackupCubit` (Task 8) and `pumpRouter`
  provides `sl<BackupCubit>()` (Task 11), so every other test that builds `HomeView` already has it.
- Produces: `class BackupStatusChip extends StatelessWidget` with `const BackupStatusChip({super.key, required this.at,
  required this.today})`, home-local; `HomeHeader({super.key, required this.shopName, required this.today,
  this.lastBackupAt})`; `HomeView` reads `BackupState.lastBackupAt`. Task 13 documents the pill.

Layout (spec D8 "Home's pill", "Home (01) change"):
- `BackupStatusChip` is a `Container` with `AppColors.blue700` and `AppRadii.pill`, padded `s12`/`s6`, around a
  `Row(mainAxisSize: min, spacing: s6)` of `AppIcons.backup` 16 and `l10n.backupPill(when)` in `TS.medium12`, both in
  `onPrimary`. `when` is `AppFormat.time` on `today`'s date, else `relativeDay` («امبارح», then «20 سبتمبر»). Solid
  `blue700` under white reads 5.69:1 where the frame's translucent white over `blue600` reads about 3.5:1 (flagged in
  the spec). It is not tappable and has no semantics of its own: its text is read as is.
- The label sits in a `Flexible`, which the spec's list does not name: at 320 dp and 2× text, «Last backup 20 September»
  is 34 px wider than the pill can be (measured: `A RenderFlex overflowed by 34 pixels on the right.` without it), so the
  label wraps inside the pill instead (flagged with the spec's wrapped button labels).
- `HomeHeader` puts the name's `Semantics` and the pill in `SizedBox(width: double.infinity, child: Wrap(alignment:
  spaceBetween, crossAxisAlignment: center, spacing: s12, runSpacing: s8))`, as `SectionHeader` does. The hero's
  start-aligned `Column` gives a bare `Wrap` loose width, and it would shrink to its content (measured: the pill's
  left edge at 540 dp instead of 16 in Arabic, its right at 275 instead of 784 in English). With no `lastBackupAt` the
  `Wrap` holds the name alone, so the hero is unchanged; a pending backup adds nothing.
- `HomeView` nests `BlocSelector<BackupCubit, BackupState, DateTime?>(selector: (state) => state.lastBackupAt)` between
  the settings selector and the day selector, so a new backup redraws the hero only, and every other backup emission
  (status, `pending`, `health`) redraws nothing.

How the tests work:
- `home_header_test`'s `pump` takes `lastBackupAt` and `textScale`. A backup at 14:14 on `sampleToday` reads «آخر نسخة
  2:14 م» in white beside a white 16 dp backup icon, on the `blue700` fill with the pill radius; older backups read
  «آخر نسخة امبارح» and «آخر نسخة 20 سبتمبر». Without `lastBackupAt` there is no pill and no «آخر نسخة».
- At 1× in both languages the pill's outer edge meets the hero's end padding (`s16` from the end edge: the left in
  Arabic, the right in English), the name starts at the start padding, and both share a vertical centre;
  `expectMeetsGuidelines` passes with the pill in the hero.
- At 320 dp and 2× text in both languages, with a backup dated 20 September (the widest label), the pill's top is the
  name's bottom plus `runSpacing` `s8`, and nothing overflows.
- `home_view_test` provides a `FakeBackupCubit` in both places it builds `HomeView` (without it,
  `ProviderNotFoundException`). One new test: no pill at first; a pushed `lastBackupAt` shows «آخر نسخة 2:14 م» and
  keeps the first `MetricTile` the same widget; a push that changes only `pending` keeps the same `HomeHeader`.
- `color_contrast_test` adds `onPrimary` on `AppColors.blue700` to the text pairs (5.69 ≥ 4.5). It is a pure colour
  pair, so it passes before the widget exists.

- [ ] **Step 1: Write the failing tests**

`test/features/home/view/widgets/home_header_test.dart`: replace

```dart
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_spacing.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/features/home/view/widgets/home_header.dart';
```

with

```dart
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_radii.dart';
import 'package:oil/app/theme/app_spacing.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/features/home/view/widgets/backup_status_chip.dart';
import 'package:oil/features/home/view/widgets/home_header.dart';
```

and replace

```dart
  Future<void> pump(
    WidgetTester tester, {
    String shopName = 'زيوت التحرير',
    Locale locale = AppLocales.arabic,
  }) => tester.pumpWidget(
    testApp(
      Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [HomeHeader(shopName: shopName, today: sampleToday)],
        ),
      ),
      framed: false,
      locale: locale,
    ),
  );
```

with

```dart
  final lastBackupAt = DateTime(2026, 9, 25, 14, 14);

  Future<void> pump(
    WidgetTester tester, {
    String shopName = 'زيوت التحرير',
    DateTime? lastBackupAt,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) => tester.pumpWidget(
    testApp(
      Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HomeHeader(
              shopName: shopName,
              today: sampleToday,
              lastBackupAt: lastBackupAt,
            ),
          ],
        ),
      ),
      framed: false,
      locale: locale,
      textScale: textScale,
    ),
  );

  Finder pill() => find.byType(BackupStatusChip);
```

and replace

```dart
    expect(
      tester.getTopLeft(find.text('Tahrir Oils')).dx,
      inset + AppSpacing.s16,
    );
  });
}
```

with

```dart
    expect(
      tester.getTopLeft(find.text('Tahrir Oils')).dx,
      inset + AppSpacing.s16,
    );
  });

  testWidgets('no backup, no pill', (tester) async {
    await pump(tester);

    expect(pill(), findsNothing);
    expect(find.textContaining('آخر نسخة'), findsNothing);
  });

  testWidgets(
    'the pill reads the time today, else the day, white on a solid blue700 pill',
    (tester) async {
      await pump(tester, lastBackupAt: lastBackupAt);

      expect(find.text('آخر نسخة 2:14 م'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('آخر نسخة 2:14 م')).style!.color,
        AppColors.white,
      );
      final icon = tester.widget<Icon>(
        find.descendant(of: pill(), matching: find.byType(Icon)),
      );
      expect(icon.icon, AppIcons.backup);
      expect(icon.size, 16);
      expect(icon.color, AppColors.white);
      final decoration =
          tester
                  .widget<Container>(
                    find.descendant(
                      of: pill(),
                      matching: find.byType(Container),
                    ),
                  )
                  .decoration
              as BoxDecoration;
      expect(decoration.color, AppColors.blue700);
      expect(decoration.borderRadius, BorderRadius.circular(AppRadii.pill));

      await pump(tester, lastBackupAt: DateTime(2026, 9, 24, 9, 30));
      expect(find.text('آخر نسخة امبارح'), findsOneWidget);

      await pump(tester, lastBackupAt: DateTime(2026, 9, 20, 9, 30));
      expect(find.text('آخر نسخة 20 سبتمبر'), findsOneWidget);
    },
  );

  for (final (locale, name, text) in [
    (AppLocales.arabic, 'زيوت التحرير', 'آخر نسخة 2:14 م'),
    (AppLocales.english, 'Tahrir Oils', 'Last backup 2:14 PM'),
  ]) {
    testWidgets(
      'at 1x the pill sits opposite the name, at the hero\'s end padding, ${locale.languageCode}',
      (tester) async {
        await pump(
          tester,
          shopName: name,
          lastBackupAt: lastBackupAt,
          locale: locale,
        );

        expect(find.text(text), findsOneWidget);
        final width = tester.getSize(find.byType(HomeHeader)).width;
        final chip = tester.getRect(pill());
        final title = tester.getRect(find.text(name));
        if (locale == AppLocales.arabic) {
          expect(chip.left, AppSpacing.s16);
          expect(title.right, width - AppSpacing.s16);
        } else {
          expect(chip.right, width - AppSpacing.s16);
          expect(title.left, AppSpacing.s16);
        }
        expect(chip.center.dy, moreOrLessEquals(title.center.dy));
        await expectMeetsGuidelines(tester);
      },
    );

    testWidgets(
      'at 320 wide and 2x text a dated pill moves under the name without overflow, ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await pump(
          tester,
          shopName: name,
          lastBackupAt: DateTime(2026, 9, 20, 9, 30),
          locale: locale,
          textScale: 2,
        );

        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(pill()).top,
          tester.getRect(find.text(name)).bottom + AppSpacing.s8,
        );
      },
    );
  }
}
```

`test/features/home/view/home_view_test.dart`: replace

```dart
import 'package:oil/core/widgets/metric_tile.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/home/view/home_view.dart';
import 'package:oil/features/home/view/widgets/home_header.dart';
```

with

```dart
import 'package:oil/core/widgets/metric_tile.dart';
import 'package:oil/features/backup/view_model/backup_cubit.dart';
import 'package:oil/features/backup/view_model/backup_state.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/home/view/home_view.dart';
import 'package:oil/features/home/view/widgets/backup_status_chip.dart';
import 'package:oil/features/home/view/widgets/home_header.dart';
```

and replace

```dart
import '../../../support/debts.dart';
```

with

```dart
import '../../../support/backup.dart';
import '../../../support/debts.dart';
```

and replace

```dart
  late FakeSettingsCubit settingsCubit;
```

with

```dart
  late FakeSettingsCubit settingsCubit;
  late FakeBackupCubit backupCubit;
```

and replace

```dart
    addTearDown(settingsCubit.close);
    await tester.pumpWidget(
      testApp(
        MultiBlocProvider(
          providers: [
            BlocProvider<SettingsCubit>.value(value: settingsCubit),
            BlocProvider<HomeCubit>.value(value: cubit),
          ],
```

with

```dart
    addTearDown(settingsCubit.close);
    backupCubit = FakeBackupCubit(BackupState(today: sampleToday));
    addTearDown(backupCubit.close);
    await tester.pumpWidget(
      testApp(
        MultiBlocProvider(
          providers: [
            BlocProvider<SettingsCubit>.value(value: settingsCubit),
            BlocProvider<BackupCubit>.value(value: backupCubit),
            BlocProvider<HomeCubit>.value(value: cubit),
          ],
```

and replace

```dart
  testWidgets('no debtor reads «مفيش ديون» without the danger tone', (
```

with

```dart
  testWidgets(
    'the pill follows the last backup and redraws the hero alone, a pending change nothing',
    (tester) async {
      await pump(tester, _loaded());
      final tile = tester.widget(find.byType(MetricTile).first);

      expect(find.byType(BackupStatusChip), findsNothing);

      final at = DateTime(2026, 9, 25, 14, 14);
      backupCubit.push(BackupState(today: sampleToday, lastBackupAt: at));
      await tester.pumpAndSettle();

      expect(find.text('آخر نسخة 2:14 م'), findsOneWidget);
      expect(tester.widget(find.byType(MetricTile).first), same(tile));

      final header = tester.widget(find.byType(HomeHeader));
      backupCubit.push(
        BackupState(today: sampleToday, lastBackupAt: at, pending: true),
      );
      await tester.pumpAndSettle();

      expect(tester.widget(find.byType(HomeHeader)), same(header));
    },
  );

  testWidgets('no debtor reads «مفيش ديون» without the danger tone', (
```

and replace

```dart
    addTearDown(settings.close);
    final router = GoRouter(
```

with

```dart
    addTearDown(settings.close);
    final backup = FakeBackupCubit(BackupState(today: sampleToday));
    addTearDown(backup.close);
    final router = GoRouter(
```

and replace

```dart
              BlocProvider<SettingsCubit>.value(value: settings),
              BlocProvider<HomeCubit>.value(value: cubit),
```

with

```dart
              BlocProvider<SettingsCubit>.value(value: settings),
              BlocProvider<BackupCubit>.value(value: backup),
              BlocProvider<HomeCubit>.value(value: cubit),
```

`test/app/theme/color_contrast_test.dart`: replace

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/color_scheme.dart';
```

with

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/color_scheme.dart';
```

and replace

```dart
    'error on surfaceContainer': (scheme.error, scheme.surfaceContainer),
  };
```

with

```dart
    'error on surfaceContainer': (scheme.error, scheme.surfaceContainer),
    'onPrimary on blue700, home\'s backup pill': (
      scheme.onPrimary,
      AppColors.blue700,
    ),
  };
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/home/view/widgets/home_header_test.dart test/features/home/view/home_view_test.dart test/app/theme/color_contrast_test.dart`
Expected:
- `home_header_test.dart` fails to compile, first with `Error when reading
  'lib/features/home/view/widgets/backup_status_chip.dart': No such file or directory`, then `No named parameter with
  the name 'lastBackupAt'.` and `Undefined name 'BackupStatusChip'.`, then `The Dart compiler exited unexpectedly.`
- `home_view_test.dart` fails to compile with the same missing file and `Undefined name 'BackupStatusChip'.`
- `color_contrast_test.dart` passes, the new pair included.
- The run ends with `+17 -2: Some tests failed.` (two load failures; 17 contrast tests).

- [ ] **Step 3: The pill** — `lib/features/home/view/widgets/backup_status_chip.dart`

```dart
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_radii.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/presentation/utils/relative_day.dart';
import '../../../../core/utils/app_format.dart';

class BackupStatusChip extends StatelessWidget {
  final DateTime at;
  final DateTime today;

  const BackupStatusChip({super.key, required this.at, required this.today});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final languageCode = context.locale;
    final foreground = context.colorScheme.onPrimary;
    final when = DateUtils.isSameDay(at, today)
        ? AppFormat.time(at, languageCode)
        : relativeDay(l10n, languageCode, at, today: today);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s12,
        vertical: AppSpacing.s6,
      ),
      decoration: BoxDecoration(
        color: AppColors.blue700,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.s6,
        children: [
          Icon(AppIcons.backup, size: 16, color: foreground),
          Flexible(
            child: Text(
              l10n.backupPill(when),
              style: TS.medium12.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: The hero holds it** — `lib/features/home/view/widgets/home_header.dart`

Replace

```dart
import '../../../../core/utils/app_format.dart';

class HomeHeader extends StatelessWidget {
  final String shopName;
  final DateTime today;

  const HomeHeader({super.key, required this.shopName, required this.today});
```

with

```dart
import '../../../../core/utils/app_format.dart';
import 'backup_status_chip.dart';

class HomeHeader extends StatelessWidget {
  final String shopName;
  final DateTime today;
  final DateTime? lastBackupAt;

  const HomeHeader({
    super.key,
    required this.shopName,
    required this.today,
    this.lastBackupAt,
  });
```

and replace

```dart
              children: [
                Semantics(
                  namesRoute: switch (defaultTargetPlatform) {
                    TargetPlatform.android ||
                    TargetPlatform.fuchsia ||
                    TargetPlatform.linux ||
                    TargetPlatform.windows => true,
                    TargetPlatform.iOS || TargetPlatform.macOS => null,
                  },
                  header: true,
                  child: Text(
                    shopName,
                    style: TS.bold20.copyWith(color: scheme.onPrimary),
                  ),
                ),
```

with

```dart
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.s12,
                    runSpacing: AppSpacing.s8,
                    children: [
                      Semantics(
                        namesRoute: switch (defaultTargetPlatform) {
                          TargetPlatform.android ||
                          TargetPlatform.fuchsia ||
                          TargetPlatform.linux ||
                          TargetPlatform.windows => true,
                          TargetPlatform.iOS || TargetPlatform.macOS => null,
                        },
                        header: true,
                        child: Text(
                          shopName,
                          style: TS.bold20.copyWith(color: scheme.onPrimary),
                        ),
                      ),
                      if (lastBackupAt case final at?)
                        BackupStatusChip(at: at, today: today),
                    ],
                  ),
                ),
```

`lastBackupAt` is a public field, so it does not promote; the collection `if` matches it into `at`.

- [ ] **Step 5: Home reads the last backup** — `lib/features/home/view/home_view.dart`

Replace

```dart
import '../../../core/widgets/scrollable_center.dart';
import '../../settings/view_model/settings_cubit.dart';
```

with

```dart
import '../../../core/widgets/scrollable_center.dart';
import '../../backup/view_model/backup_cubit.dart';
import '../../backup/view_model/backup_state.dart';
import '../../settings/view_model/settings_cubit.dart';
```

and replace

```dart
            builder: (context, shopName) =>
                BlocSelector<HomeCubit, HomeState, DateTime>(
                  selector: (state) => state.today,
                  builder: (context, today) => HomeHeader(
                    shopName: shopName ?? l10n.appTitle,
                    today: today,
                  ),
                ),
          ),
```

with

```dart
            builder: (context, shopName) =>
                BlocSelector<BackupCubit, BackupState, DateTime?>(
                  selector: (state) => state.lastBackupAt,
                  builder: (context, lastBackupAt) =>
                      BlocSelector<HomeCubit, HomeState, DateTime>(
                        selector: (state) => state.today,
                        builder: (context, today) => HomeHeader(
                          shopName: shopName ?? l10n.appTitle,
                          today: today,
                          lastBackupAt: lastBackupAt,
                        ),
                      ),
                ),
          ),
```

- [ ] **Step 6: Run the tests to see them pass**

Run: `flutter test test/features/home/view/widgets/home_header_test.dart test/features/home/view/home_view_test.dart test/app/theme/color_contrast_test.dart`
Expected: `+45: All tests passed!` (11 header tests, 6 of them new; 17 home view tests, 1 new; 17 contrast tests, 1 new).

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1298: All tests passed!` (1290 after Task 11, and these 8). The app shell and router tests that open home
already provide `BackupCubit` (Tasks 8 and 11).

- [ ] **Step 7: Format and commit**

```bash
dart format lib/features/home test/features/home test/app/theme/color_contrast_test.dart
git add lib/features/home test/features/home test/app/theme/color_contrast_test.dart
git commit -m "Show the last backup on home's hero" -m "BackupStatusChip draws «آخر نسخة» with the time for a backup today, else the relative day, in white on a solid blue700 pill (5.69:1, where the frame's translucent white reads about 3.5:1); its label may wrap inside the pill at 2x text. HomeHeader puts the name and the pill in a full-width spaceBetween Wrap, so the pill sits opposite the name and moves under it with large text, and shows none without a backup. HomeView selects BackupState.lastBackupAt from the app-scoped BackupCubit, so only a new backup redraws the hero. The contrast test pins white on blue700." -m "Refs #24" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 13: Docs, the README, the APK build and the device run

**Files:**
- Modify: `CLAUDE.md`, `.claude/rules/architecture.md`, `.claude/rules/state-management-patterns.md`,
  `.claude/rules/localization.md`, `.claude/rules/theming.md`, `.claude/rules/widgets.md`,
  `docs/review/2026-10-03-row-7-widget-audit.md`,
  `docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md`, `README.md`

**Interfaces:**
- Consumes: the names Tasks 1–12 built, as the docs name them: `google_sign_in` 7.2.0, `googleapis` 17.0.0,
  `connectivity_plus` 7.3.2 and `http` 1.6.0, the manifest's `allowBackup="false"` and `data_extraction_rules.xml`, and
  `AppFormat.fileStamp` (Task 1); `CancelledFailure`, `IncompatibleBackupFailure`, `InvalidBackupFailure` and
  `fromException`'s pass-through (Task 3); `BackupLocalDataSource` (`VACUUM INTO`, restore by `ATTACH`) (Task 4);
  `BackupRemoteDataSource` with its bearer client and its one `on DetailedApiRequestError` (Task 5);
  `BackupRepository.keptCopies` (Task 6); `BackupCubit` (`start`, `appPaused`, `appResumed`, `backUp`, `backUpOver`,
  `restoreInstead`, `chooseCopy`, `restore`, `cancelRestore`), `BackupState` (`lastBackupAt`, `linked`, `pending`,
  `health`, `status`), `BackupStatus` and `FakeBackupCubit` (Task 7); `initBackup()` last and `OilApp`'s provider and
  `AppLifecycleListener` (Task 8); `backupWhen` (Task 9); `BackupCard` (Task 10); `SettingsView.extraCards` and the
  settings branch (Task 11); `BackupStatusChip` and `HomeHeader.lastBackupAt` (Task 12).
- Produces: documentation only (the spec's "Rules and docs" table and the README's Setup), then the verified branch
  and a debug APK. Nothing in `lib/` or `test/` changes.

No earlier task edits these nine files, so every "replace" below matches them as they are at the start of the branch.

- [ ] **Step 1: `CLAUDE.md`**

The intro, the diagram, the DI and API patterns and "Current state" add the backup; the Built list gains
`lib/features/backup/` and its four packages, the home bullet its pill and the settings bullet `extraCards`; "Not
built yet" drops "Backup is next", records what backup leaves out (spec Scope) and the issue list gains #24.

Replace

```markdown
localization and the local database are built; Products, Sales and Debts are the features with
data, Home shows the day across all three, Settings holds the shop's details, and Export hands
the numbers out as spreadsheets. The architecture below is partly built and partly the
**target** — see "Current state" for which is which before assuming anything is there.
```

with

```markdown
localization and the local database are built; Products, Sales and Debts are the features with
data, Home shows the day across all three, Settings holds the shop's details, Export hands the
numbers out as spreadsheets, and Backup keeps copies of the database in the shop's Google
Drive. The architecture below is partly built and partly the **target** — see "Current state"
for which is which before assuming anything is there.
```

and replace

```markdown
View  ←→  ViewModel (Cubit)  →  Repository  →  LocalDataSource   →  AppDatabase (Drift)
                                            ↘  RemoteDataSource  →  Supabase     (later)
```

with

```markdown
View  ←→  ViewModel (Cubit)  →  Repository  →  LocalDataSource   →  AppDatabase (Drift)
                                            ↘  RemoteDataSource  →  Google Drive (googleapis)
```

and replace

```markdown
  never catches. List methods return streams. **RemoteDataSource** (later) — a concrete
  Supabase class composed by the same repository.
```

with

```markdown
  never catches. List methods return streams. **RemoteDataSource** — a concrete class composed
  by the same repository; the one built is backup's, Google Drive through `googleapis`.
```

and replace

```markdown
  `registerFactory` (a fresh instance per screen), except the app-scoped `LocaleCubit` and
  `SettingsCubit`: `registerLazySingleton`, provided once in `OilApp`. A stream-watching one is
  started by its registration (`..watch()`) with a `dispose:` that closes it. Each feature
  registers in its own `<feature>_di.dart`, called from `core/di/dependency_injection.dart`.
```

with

```markdown
  `registerFactory` (a fresh instance per screen), except the app-scoped `LocaleCubit`,
  `SettingsCubit` and `BackupCubit`: `registerLazySingleton`, provided once in `OilApp`. A
  stream-watching one is started by its registration (`..watch()`, `..start()`) with a
  `dispose:` that closes it. Each feature registers in its own `<feature>_di.dart`, called from
  `core/di/dependency_injection.dart`.
```

and replace

```markdown
- **API** (not built): every endpoint will live in `core/network/api_constants.dart`. Never
  hardcode a URL.
```

with

```markdown
- **API** (not built): every endpoint of an `ApiClient` API will live in
  `core/network/api_constants.dart`. Never hardcode a URL. Backup's Drive calls name none:
  `googleapis` builds them.
```

and replace

```markdown
The app shell, theme, localization, the Drift database, Products, Sales, Debts, Home, Settings
and the Excel export are built. `flutter analyze` is clean and the suite passes. The app is
Android only: the id is `com.flutterknights.oil`, the launcher label «الجنزوري», and release
builds sign with `android/key.properties` when it exists (the README has the steps).
```

with

```markdown
The app shell, theme, localization, the Drift database, Products, Sales, Debts, Home, Settings,
the Excel export and the Google Drive backup are built. `flutter analyze` is clean and the suite
passes. The app is Android only: the id is `com.flutterknights.oil`, the launcher label
«الجنزوري», and release builds sign with `android/key.properties` when it exists (the README has
the steps).
```

and replace

```markdown
  Home imports debts, sales and products, and reads the app-scoped `SettingsCubit` for the hero's
  name; nothing imports home. Spec and plan:
  `docs/superpowers/specs/2026-10-09-home-design.md` and the matching plan.
```

with

```markdown
  Home imports debts, sales and products, and reads the app-scoped `SettingsCubit` for the hero's
  name and `BackupCubit` for the last-backup pill opposite it (`BackupStatusChip`); nothing
  imports home. Spec and plan: `docs/superpowers/specs/2026-10-09-home-design.md` and the
  matching plan.
```

and replace

```markdown
  untouched. Settings imports no other feature: `SettingsView(extraCard:)` is a slot after the
  preferences card, which the router's settings branch fills with export's card. Spec and plan:
  `docs/superpowers/specs/2026-10-09-settings-design.md` and the matching plan.
```

with

```markdown
  untouched. Settings imports no other feature: `SettingsView(extraCards:)` draws a list of cards
  after the preferences card, which the router's settings branch fills with backup's card, then
  export's. Spec and plan: `docs/superpowers/specs/2026-10-09-settings-design.md` and the
  matching plan.
```

and replace

```markdown
  in `tester.runAsync` with `pump`: the card's listener runs in the fake zone, the file write in
  the real one.
```

with

```markdown
  in `tester.runAsync` with `pump`: the card's listener runs in the fake zone, the file write in
  the real one.
- `lib/features/backup/` — 09's backup card («النسخ الاحتياطي · Google Drive») and its three
  sheets (the copies, the destructive confirmation, a new install's first-backup question),
  automatic backups, and the last backup home's pill shows. Backup imports no other feature; only
  the router, DI, `OilApp` and home import it. `BackupLocalDataSource` snapshots the open database
  with `VACUUM INTO` and restores a copy in place: `ATTACH`, validate (`user_version`,
  `quick_check`, `foreign_key_check`, every table's columns), then one transaction that replaces
  every table and keeps each `sqlite_sequence` at the higher of the copy's and this phone's, so no
  invoice number repeats; `markTablesUpdated` then re-runs every watching query.
  `BackupRemoteDataSource`, the app's first remote data source, keeps the copies in Drive's hidden
  `appDataFolder` (`drive.appdata`) through `googleapis` over a private bearer `http.Client`, and
  authorizes through `google_sign_in`'s authorization client only: no sign-in, no Web client.
  Uploads are resumable and named `oil_<AppFormat.fileStamp>.sqlite` in UTC; the newest three
  (`BackupRepository.keptCopies`) are kept. `BackupCubit` is the third app-scoped Cubit, a
  `HydratedCubit` holding `lastBackupAt`, `linked` and `pending`; `OilApp` provides it, and its
  `AppLifecycleListener` calls `appPaused()` and `appResumed()`, which back up a linked install
  with unsaved changes and retry once the network returns. Its failures are `CancelledFailure`,
  `IncompatibleBackupFailure` and `InvalidBackupFailure`. Spec and plan:
  `docs/superpowers/specs/2026-10-10-google-drive-backup-design.md` and the matching plan.
- `google_sign_in` 7.2.0, `googleapis` 17.0.0 (imported `as drive` in the remote data source),
  `connectivity_plus` 7.3.2 and `http` 1.6.0 are dependencies. Tests mock `GoogleSignIn`,
  `GoogleSignInAuthorizationClient` and `Connectivity` with mocktail and answer Drive with a
  `MockClient`, so no test touches a Google or connectivity channel; `BackupCubit` starts
  unlinked, so app tests never reach either. The manifest turns Android's Auto Backup off
  (`allowBackup="false"`, and `data_extraction_rules.xml` for device transfer), so a reinstall
  starts empty and unlinked. The README has the Google Cloud setup a phone needs.
```

and replace

```markdown
use that the code has not defined. Backup is next: it brings 09's backup card and home's backup
pill (`BackupStatusChip`). The export has no period picker, so a month exports only while it is
current (export spec D5). Thermal printing stays deferred. Picking which invoice a payment goes
to («اختيار فاتورة معينة») and voiding or editing a payment wait for a frame (debts spec D10).
Issue #3 built the kit and the shell, issue #6 the database and Products, issue #12 Sales, issue
#14 the invoice, issue #16 Debts, issue #18 Home, issue #20 Settings and issue #22 the Excel
export.
```

with

```markdown
use that the code has not defined. The export has no period picker, so a month exports only
while it is current (export spec D5). Backup runs only while the app is open, makes no scheduled
daily copy, and never shows, switches or signs out of the Google account (backup spec D2): no
frame draws them. Thermal printing stays deferred. Picking which invoice a payment goes to
(«اختيار فاتورة معينة») and voiding or editing a payment wait for a frame (debts spec D10).
Issue #3 built the kit and the shell, issue #6 the database and Products, issue #12 Sales, issue
#14 the invoice, issue #16 Debts, issue #18 Home, issue #20 Settings, issue #22 the Excel export
and issue #24 the Google Drive backup.
```

- [ ] **Step 2: `.claude/rules/architecture.md`**

The diagram and the two data source layers gain backup's (spec "Rules and docs"); backup joins the import rules and
settings' list slot; `BackupCubit` is no longer "later"; the URL rule is scoped to an `ApiClient`.

Replace

```markdown
View  ←→  ViewModel (Cubit)  →  Repository  →  LocalDataSource   →  AppDatabase (Drift)
                                            ↘  RemoteDataSource  →  Supabase     (later)
```

with

```markdown
View  ←→  ViewModel (Cubit)  →  Repository  →  LocalDataSource   →  AppDatabase (Drift)
                                            ↘  RemoteDataSource  →  Google Drive (googleapis)
```

and replace

```markdown
  Dart into both `watchDebtors()` and `watchStatement(id)`, so 06 and 07 cannot disagree.
- **RemoteDataSource** (`features/<f>/data/<f>_remote_data_source.dart`) — (later — a
  concrete Supabase class composed by the same repository, no interface) `ApiClient` +
  models only. Throws on failure; never catches. `guard()` in the repository does the
  catching.
```

with

```markdown
  Dart into both `watchDebtors()` and `watchStatement(id)`, so 06 and 07 cannot disagree.
  `BackupLocalDataSource` also holds `File`s in `path_provider`'s temporary directory: a
  `VACUUM INTO` snapshot to upload, and a download to restore.
- **RemoteDataSource** (`features/<f>/data/<f>_remote_data_source.dart`) — a concrete class
  composed by the same repository, no interface. Throws on failure; `guard()` in the repository
  does the catching. The one built is `BackupRemoteDataSource`: Google Drive v3 through
  `googleapis`, over its own bearer `http.Client` that times out each request and is closed after
  each call, authorized through `google_sign_in`'s authorization client. `googleapis` owns its
  URLs, so the `api_constants.dart` rule below is for an `ApiClient` API, and `core/network/`
  stays unbuilt. Its one catch is `on DetailedApiRequestError`: Play services may hand back a
  token Drive has revoked, so a 401 clears the token, authorizes again and retries once; anything
  else rethrows.
- A data source may throw a `Failure` it detects, and `Failure.fromException` passes it through:
  `NetworkFailure` when `checkConnectivity()` reports `[none]`, `InvalidBackupFailure` for a short
  download or a bad copy, `IncompatibleBackupFailure` for another schema version.
```

and replace

```markdown
never imports sales, sales never imports debts, nothing imports home or export, and settings
imports no other feature.
```

with

```markdown
never imports sales, sales never imports debts, nothing imports home or export, and settings
and backup import no other feature.
```

and replace

```markdown
Settings names no feature that reads it: `SettingsView` takes one optional `extraCard`, drawn
after the preferences card, and the router's settings branch fills it with
`BlocProvider(create: (_) => sl<ExportCubit>(), child: const ExportCard())`.
```

with

```markdown
Settings names no feature that reads it: `SettingsView` takes `extraCards`, drawn in order after
the preferences card, and the router's settings branch passes `[const BackupCard(),
BlocProvider(create: (_) => sl<ExportCubit>(), child: const ExportCard())]`.

Backup is read the same way: only the router (`BackupCard`), DI, `OilApp` (the provider and the
lifecycle listener) and home import it, and home imports only `BackupCubit` and `BackupState`,
for its pill.
```

and replace

```markdown
- App-scoped Cubits shared above the router (`LocaleCubit`, `SettingsCubit`, later
  `BackupCubit`) are `registerLazySingleton` and provided once in `OilApp` with
  `BlocProvider.value`. `SettingsCubit` is started by its registration (`..watch()`) and closed
  by its `dispose`; get_it disposes the last registered first, so `sl.reset()` closes it before
  the database. A test that mounts a reader without `OilApp` provides `FakeSettingsCubit`
  (`test/support/settings.dart`) or, over the database, `sl<SettingsCubit>()`.
```

with

```markdown
- App-scoped Cubits shared above the router (`LocaleCubit`, `SettingsCubit`, `BackupCubit`) are
  `registerLazySingleton` and provided once in `OilApp` with `BlocProvider.value`.
  `SettingsCubit` is started by its registration (`..watch()`) and closed by its `dispose`;
  get_it disposes the last registered first, so `sl.reset()` closes it before the database.
  `BackupCubit`, a `HydratedCubit`, is started the same way (`..start()`) by `initBackup()`, which
  runs last, so `sl.reset()` closes it first. A test that mounts a reader without `OilApp`
  provides `FakeSettingsCubit` (`test/support/settings.dart`) and `FakeBackupCubit`
  (`test/support/backup.dart`) or, over the database, `sl<SettingsCubit>()` and
  `sl<BackupCubit>()`.
```

and replace

```markdown
| Data source | `<Feature>LocalDataSource` (later `…RemoteDataSource`) | `ProductsLocalDataSource` |
```

with

```markdown
| Data source | `<Feature>LocalDataSource`, `<Feature>RemoteDataSource` | `ProductsLocalDataSource`, `BackupRemoteDataSource` |
```

and replace

```markdown
- With the remote data source, every endpoint lives in `core/network/api_constants.dart` —
  never a hardcoded URL
```

with

```markdown
- With an `ApiClient` remote data source, every endpoint lives in
  `core/network/api_constants.dart` — never a hardcoded URL. `BackupRemoteDataSource` names
  none: `googleapis` builds Drive's URLs
```

- [ ] **Step 3: `.claude/rules/state-management-patterns.md`**

`BackupCubit` beside `SettingsCubit` under "Stream-subscribing Cubits", and its restore chain under
"Confirm-then-continue" (spec "Rules and docs", D6, D7).

Replace

```markdown
status for the threshold stepper, as `ProductsLoaded` does: a step emits `inProgress`, then
`idle` or `failed` with the failure, and a stream emission keeps the held status. The stream
redraws the stepper's value; nothing is optimistic.
```

with

```markdown
status for the threshold stepper, as `ProductsLoaded` does: a step emits `inProgress`, then
`idle` or `failed` with the failure, and a stream emission keeps the held status. The stream
redraws the stepper's value; nothing is optimistic.

`BackupCubit` is app-scoped too, and a `HydratedCubit`: `lastBackupAt`, `linked` and `pending`
survive a restart. Its registration calls `start()`, which subscribes to the database's changes;
each marks `pending`, and a change count read before an upload lets success clear `pending` only
if no write landed meanwhile. A tap ends in an outcome status the card's listener turns into a
snackbar (`backedUp`, `restored`, `failed`). An automatic run (`autoBackingUp`, from `start()`,
`appPaused()` or `appResumed()`) ends `idle` and leaves its result only in `health`, which the
card's status line draws. `linked` gates both the first-backup question and automatic runs, and
no failure clears it. A network or timeout failure subscribes to `watchOnline()` once per offline
episode: the subscription is held until a backup succeeds or the Cubit closes, never made again
by a failed retry, and each `true` retries. `close()` cancels both subscriptions.
```

and replace

```markdown
so an equal confirmation fires again. The View then reopens 03b with the pending line. `buildWhen` keeps the form under the
sheet here too.
```

with

```markdown
so an equal confirmation fires again. The View then reopens 03b with the pending line. `buildWhen` keeps the form under the
sheet here too.

`BackupCubit`'s restore chain is a status carrying the copies: `found` (the account already has
copies; the first-backup question) and `choosing` (the copies sheet, then the destructive
confirmation). The card's listener opens the sheets and calls `restoreInstead()`, `backUpOver()`
or `restore(copy)`; anything else calls `cancelRestore()`, which returns to `idle`, so an equal
`found` or `choosing` opens the sheets again.
```

- [ ] **Step 4: `.claude/rules/localization.md`**

Backup times beside the relative day, and the file names nobody sees (spec "Rules and docs", D3, D8).

Replace

```markdown
  debts screens share it; it sits beside `enum_localization.dart` because it reads
  `AppLocalizations`, which `core/utils/` never imports.
```

with

```markdown
  debts screens share it; it sits beside `enum_localization.dart` because it reads
  `AppLocalizations`, which `core/utils/` never imports.
- A backup's time is `relativeDay` and `AppFormat.time` joined by `backupWhen`
  (`lib/features/backup/view/widgets/backup_text.dart`): «النهارده 2:14 م». Home's pill shows the
  time alone for a backup today («آخر نسخة 2:14 م»), else the relative day. Drive file names use
  `AppFormat.fileStamp` (`yyyy-MM-dd_HH-mm-ss` in UTC, Latin digits) and are never shown.
```

- [ ] **Step 5: `.claude/rules/theming.md`**

The pill's fill under "Contrast" (spec D8).

Replace

```markdown
- Text buttons use `blue700`, not `primary`: a text button cannot know whether it sits on white
  or on the grey page, and `blue600` on the page is 4.32:1.
```

with

```markdown
- Text buttons use `blue700`, not `primary`: a text button cannot know whether it sits on white
  or on the grey page, and `blue600` on the page is 4.32:1.
- Home's `BackupStatusChip` fills `AppColors.blue700` under `onPrimary` (5.69:1), not the frame's
  translucent white over the `blue600` hero (about 3.5:1); `color_contrast_test.dart` pins it.
```

- [ ] **Step 6: `.claude/rules/widgets.md`**

The backup card's tones join the table (spec D8).

Replace

```markdown
| success feedback | `success` |
```

with

```markdown
| success feedback | `success` |
| a backup waiting for the internet (09's status line) | `warning` |
| a backup that failed (09's status line) | `danger` |
| the last backup made, and the backup card's icon | `success` |
```

- [ ] **Step 7: `docs/review/2026-10-03-row-7-widget-audit.md`**

`ExportCard`'s row names `extraCards`, and the backup card and the pill join it.

Replace

```markdown
| `ExportCard` (built, issue #22) | export (09) | The kit spec's `ExportButtonGrid`: a `SectionCard` with «تصدير Excel» and five equal-width tonal success buttons, at most three per row, as many as fit the widest label on one line. It lives in `lib/features/export/view/widgets/`, and the router puts it in `SettingsView.extraCard`, since settings imports no other feature |
```

with

```markdown
| `ExportCard` (built, issue #22) | export (09) | The kit spec's `ExportButtonGrid`: a `SectionCard` with «تصدير Excel» and five equal-width tonal success buttons, at most three per row, as many as fit the widest label on one line. It lives in `lib/features/export/view/widgets/`, and the router puts it in `SettingsView.extraCards`, since settings imports no other feature |
| `BackupCard` (built, issue #24) | backup (09) | A `SectionCard`: the green backup icon beside «النسخ الاحتياطي · Google Drive» over a status line (running, waiting for the internet in `warning`, failed in `danger`, the last backup in `success`), the note, and «نسخ دلوقتي» (tonal info) and «استرجاع نسخة» (ghost) side by side. Its three sheets (the copies, the destructive confirmation, the first-backup question) are undrawn. The router puts it first in `SettingsView.extraCards` |
| `BackupStatusChip` (built, issue #24) | home (01) | «آخر نسخة 2:14 م» in white on a solid `blue700` pill, opposite the shop's name and under it with large text; hidden with no backup, not tappable. The frame's translucent white fails contrast (theming.md) |
```

- [ ] **Step 8: `docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md`**

The feature table builds `BackupStatusChip` and the backup card; "Backup" records what issue #24 built (spec D2, D3,
D4, D5, D7, Packages); the two design-review items are answered (spec "Rules and docs").

Replace

```markdown
| home | `HomeHeader` (blue hero; date in white, D6; built in issue #18, full bleed under the status bar) and `LowStockCard` (issue #18); `BackupStatusChip` (solid `blue700` fill, white text — the design's alpha pill fails contrast) waits for backup |
```

with

```markdown
| home | `HomeHeader` (blue hero; date in white, D6; built in issue #18, full bleed under the status bar) and `LowStockCard` (issue #18); `BackupStatusChip` (solid `blue700` fill, white text — the design's alpha pill fails contrast), built in issue #24 opposite the shop's name |
```

and replace

```markdown
| settings | Issue #20 built 09's first two cards from the kit (`DividedList`, `AppListTile`, `CustomBadge`, `CustomSegmentedControl`, `QuantityStepper`). Issue #22 built `ExportButtonGrid` as export's `ExportCard` (`CustomElevatedButton(tonal, tone: success, compact)`), which the router puts in `SettingsView.extraCard`. The backup card waits for backup |
```

with

```markdown
| settings | Issue #20 built 09's first two cards from the kit (`DividedList`, `AppListTile`, `CustomBadge`, `CustomSegmentedControl`, `QuantityStepper`). Issue #22 built `ExportButtonGrid` as export's `ExportCard` (`CustomElevatedButton(tonal, tone: success, compact)`). Issue #24 built backup's `BackupCard` (`SectionCard`, `CustomElevatedButton` tonal info and ghost) and its three sheets on `showAppBottomSheet`. The router puts both in `SettingsView.extraCards`, the backup card first |
```

and replace

```markdown
- **Backup.** Google Drive's app-data folder (`google_sign_in` 7.2, `googleapis` 17,
  `extension_google_sign_in_as_googleapis_auth` 3, scope `drive.appdata`): one copy of the
  SQLite file per backup, the last three kept, a restore offered on first sign-in, restore
  always behind a destructive confirmation. `BackupCubit` is app-scoped — the home chip and
  Settings share it — so it is `registerLazySingleton` and provided once above the router with
  `BlocProvider.value`, like `LocaleCubit`.
```

with

```markdown
- **Backup.** Google Drive's hidden app-data folder (`google_sign_in` 7.2, `googleapis` 17,
  scope `drive.appdata`), built in issue #24 (backup spec): authorization only, through
  `google_sign_in`'s authorization client, with no sign-in and no Web client (D2); requests over
  the remote data source's own bearer `http.Client`, which replaced
  `extension_google_sign_in_as_googleapis_auth` (its client is never closed and has no timeout).
  One resumable upload of a `VACUUM INTO` snapshot per backup, the last three kept; a restore in
  place over the open database (D5), always behind a destructive confirmation. "A restore offered
  on first sign-in" became the first-backup question: a new install's first backup asks before
  uploading over copies the account already holds (D7). `BackupCubit` is app-scoped — the home
  chip and Settings share it — so it is `registerLazySingleton` and provided once above the
  router with `BlocProvider.value`, like `LocaleCubit`.
```

and replace

```markdown
- Home promises a profit card in the notes but shows customers; "عرض الكل" and the backup pill
  have no destination.
```

with

```markdown
- Home promises a profit card in the notes but shows customers; "عرض الكل" and the backup pill
  have no destination. The backup pill (issue #24) still has none and is not tappable (backup
  spec D8, flagged).
```

and replace

```markdown
- Restore has no confirmation, no backup choice, and no running, failed, offline or
  signed-out states.
```

with

```markdown
- Restore has no confirmation, no backup choice, and no running, failed, offline or
  signed-out states. Issue #24 settled all but the last: a copies sheet, a destructive
  confirmation that warns while changes are not backed up, and 09's running, failed and offline
  status lines. There is no signed-out state, since the app only authorizes (backup spec D2, D8).
```

- [ ] **Step 9: `README.md`**

The Google Cloud setup (spec "Setup (README)"), after "Release builds", whose release key it names.

Replace

```markdown
falling back to the debug key. `key.properties`, `*.jks` and `*.keystore` are git-ignored; never
commit them.
```

with

````markdown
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
````

- [ ] **Step 10: Verify everything**

```bash
dart format --output=none --set-exit-if-changed lib test
git status --short
flutter analyze
flutter test
```

Expected:
- `dart format` prints `Formatted 348 files (0 changed)` and exits 0. If it changes anything, an earlier task skipped
  its format step: run `dart format lib test` and commit the result with this task.
- `git status --short` lists the nine files from Steps 1–9 and nothing else.
- `flutter analyze` prints `No issues found!`
- `flutter test` ends with `+1298: All tests passed!`, Task 12's count: the docs add no test.

Then check the import rules by hand:

```bash
grep -rlE "^import .*/backup/" lib | grep -v "^lib/features/backup/" | sort
grep -rn "^import .*/backup/" lib/features/home
grep -rnE "^import .*/(products|sales|debts|home|export|settings)/" lib/features/backup
grep -rnE "^import .*/(products|sales|debts|home|export|backup)/" lib/features/settings
grep -rlE "package:(google_sign_in|googleapis|connectivity_plus|http)/" lib | sort
grep -rn "googleapis/drive/v3.dart" lib test
```

Expected:
- The first prints `lib/app/app.dart`, `lib/app/routes/app_router.dart`, `lib/core/di/dependency_injection.dart` and
  `lib/features/home/view/home_view.dart`.
- The second prints `home_view.dart`'s two imports, `backup/view_model/backup_cubit.dart` and
  `backup/view_model/backup_state.dart`.
- The third and the fourth print nothing and exit 1: backup and settings import no other feature.
- The fifth prints `lib/core/error/failures.dart`, `lib/features/backup/backup_di.dart` and
  `lib/features/backup/data/backup_remote_data_source.dart`.
- The sixth prints four imports: `lib/core/error/failures.dart` and `test/core/error/failures_test.dart`, each
  continued on the next line by `show ApiRequestError, DetailedApiRequestError` (Task 3), and
  `lib/features/backup/data/backup_remote_data_source.dart` and
  `test/features/backup/data/backup_remote_data_source_test.dart`, each `as drive` (Task 5).

- [ ] **Step 11: Build the debug APK**

CI builds no APK. This build is what proves the Android side compiles with no Gradle change (spec Packages):
`google_sign_in_android` 7.2.17 (minSdk 24, `compileSdk` 36, `play-services-auth` 21.6.0) applies no Kotlin plugin
over its Kotlin sources, so under the app's `android.builtInKotlin=false` Flutter's Gradle plugin applies
`kotlin-android` 2.3.20 to it, on AGP 9.0.1; `connectivity_plus` is Java. The manifest merge adds their `INTERNET`
and `ACCESS_NETWORK_STATE` and keeps Task 1's `allowBackup="false"` and `dataExtractionRules`. This is the only task
that builds an APK, and `flutter clean` is not needed.

```bash
flutter build apk --debug --target-platform android-arm64
ls -l build/app/outputs/flutter-apk/app-debug.apk
```

Expected: the build ends with `✓ Built build/app/outputs/flutter-apk/app-debug.apk`, and `ls -l` prints its size in
bytes. Record the path and the size for the PR description; Play services' auth libraries make it larger than #22's
(132.7 MB). If Gradle or the manifest merge fails, stop and report the error; do not edit Gradle files or the
manifest in this task.

- [ ] **Step 12: Commit**

```bash
git add CLAUDE.md .claude/rules/architecture.md .claude/rules/state-management-patterns.md .claude/rules/localization.md .claude/rules/theming.md .claude/rules/widgets.md docs/review/2026-10-03-row-7-widget-audit.md docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md README.md
git commit -m "Document the Google Drive backup" -m "CLAUDE.md lists the backup feature, its four packages, Auto Backup off, the third app-scoped Cubit, home's pill and settings' extraCards, and records what backup leaves out; architecture.md makes Google Drive the remote data source, with its bearer client, its one catch and the Failures a data source may throw, and adds backup to the import rules and BackupCubit to DI; state-management-patterns.md describes the hydrated BackupCubit and its restore chain; localization.md the backup times and the UTC file names; theming.md the pill's blue700; widgets.md the backup tones; the row 7 audit and the design-system spec mark BackupCard and BackupStatusChip built; the README gains the Google Cloud setup." -m "Refs #24" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

- [ ] **Step 13: Review reports (with the user)**

Once the branch is green, run `/code-review` and then `/simplify` on the branch. Save both reports under
`docs/review/`, named for the day they run and the issue: `<date>-issue-24-code-review.md` and
`<date>-issue-24-simplify.md`. Commit them with the fixes the user accepts. Then push, open the PR against `main` with
the user, and squash-merge it only when the user says so. The PR description records the APK size from Step 11, the
device run below, and what was flagged to the design owner (spec Risks): authorization without a visible account and
no sign-out or switch (D2); the status lines, including the red one that waits for a tap, the snackbars, the three
sheets and the confirmation's pending warning (D7, D8); a dismissed picker that may show the account error (D2); the
solid pill, hidden with no backup, not tappable, its label wrapping inside it at 2× text (D8); no scheduled backup;
wrapped labels at 320 dp; a restore making the next copy (D6).

- [ ] **Step 14: Device run (the user)**

No schema change, so no data needs clearing. First do the README's Google Cloud setup with this machine's debug SHA-1,
on a phone with Google Play services and at least two Google accounts. Install the APK from Step 11 (or `flutter run`).
Have real data: a few products, a كاش sale, a part-paid آجل sale.

1. **The card:** «الإعدادات» shows «النسخ الاحتياطي · Google Drive» under the preferences card and above «تصدير Excel»,
   the green icon, «لسه ما اتعملتش نسخة», the note, «نسخ دلوقتي» and «استرجاع نسخة»; home's hero shows no pill.
2. **First backup:** with an account that holds no copies yet, tap «نسخ دلوقتي». Play services' account picker and
   consent open (with several accounts, pick the shop's); the button spins, then «اتعملت نسخة احتياطية», the line
   «آخر نسخة: النهارده <time>» in green, and home's hero shows «آخر نسخة <time>» opposite the name. Tap again: no
   picker this time.
3. **Dismissed picker:** after clearing the app's data, tap «نسخ دلوقتي» and dismiss the account picker; tap again,
   pick the account and dismiss the consent. Note what each shows: nothing is expected (status 16,
   `CancelledFailure`); «ما قدرناش نوصل لحساب جوجل، حاول تاني» means another status, which the PR records.
4. **Automatic backup:** save a sale, then send the app to the background. Reopen: the line's time moved, with no
   prompt and no snackbar.
5. **Offline:** turn on airplane mode, save a sale, background the app and reopen: the line reads «هيتنسخ أول ما النت
   يرجع» in amber. Turn airplane mode off: within moments the line returns to green with a new time. Then, more than
   an hour after the last backup, repeat with airplane mode on from the start: the line still turns amber, not red
   (`NetworkFailure` from the connectivity check).
6. **Interrupted upload:** start «نسخ دلوقتي» on a slow network and background the app at once, or turn airplane mode
   on mid-upload. Drive keeps no partial copy (step 8 lists none), and the next resume backs up again.
7. **Pruning:** make five backups in a row. «استرجاع نسخة» lists three, newest first.
8. **Restore with live tabs:** open 02 and 06, then on 09 «استرجاع نسخة», pick an older copy, read the confirmation
   (with a sale saved since the last backup it adds «في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.») and confirm:
   «اترجعت النسخة»; 02, 06, home and 09's shop name show the copy's data at once, with no restart. Save a sale: its
   invoice number is above every number this phone printed before the restore.
9. **A second phone or a reinstall:** on a fresh install with the same account, the first «نسخ دلوقتي» shows «في نسخ
   على الحساب ده» instead of uploading. «استرجاع نسخة» there leads to the restore; «نسخ الموبايل ده» uploads. Before
   either, dismiss the question once, save a sale and background the app: nothing uploads («استرجاع نسخة» lists the
   same copies).
10. **Reinstall after Google's device backup:** on a phone whose Google backup ran with an older build installed,
    reinstall this one: it starts empty and reaches step 9's question (Auto Backup is off). If a second phone is at
    hand, a device-to-device transfer also leaves the shop's data behind.
11. **English:** Settings → English. The card reads «Backup · Google Drive», «Back up now», «Restore a copy»; home's
    pill «Last backup <time>». At the largest system font the pill moves under the name and the card's labels wrap
    inside their buttons without overflow stripes. Switch back to Arabic.
12. **After a week:** if the consent screen is still in Testing, a backup a week after the grant shows whether the
    grant expired (the line turns red); publish the consent screen before handing the phone over.

Note anything that differs in the PR description.
