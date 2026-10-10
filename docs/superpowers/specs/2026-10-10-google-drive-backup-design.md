# Google Drive backup — Design

**Date:** 2026-10-10
**Status:** Approved 2026-10-10 (every open question settled with its recommended answer, as the user authorized)
**Issue:** #24 · "Google Drive backup: back up, restore and the last-backup pill (09, 01)" · PR → `main`
**Source design:** row 7 PDF frame 09's backup card («النسخ الاحتياطي · Google Drive», «آخر نسخة: النهارده 2:14 م»,
«بيحتفظ بآخر 3 نسخ · بيكمل لوحده أول ما النت يرجع», «نسخ دلوقتي», «استرجاع نسخة») and frame 01's hero pill («آخر نسخة
2:14 م»)
**Builds on:** `2026-10-09-settings-design.md` (D2), `2026-10-09-home-design.md` (D6), `2026-10-09-excel-export-design.md`
(D1, whose `extraCard` this widens), and the kit spec's "Backup" line, its `BackupStatusChip` row and its design-review
items on the pill's destination (:819) and restore's missing states (:828)

## Intent

Keep the shop's data safe off the phone. A tap on 09 copies the database to the shop's Google Drive; then the app copies
it by itself when something changed and it goes to the background, retrying when the internet returns. Drive keeps the
newest three; one can replace this phone's data without a restart. Home shows when the last copy was made.

**Success:**

- 09 shows the backup card above «تصدير Excel»; «نسخ دلوقتي» asks for Drive once and shows «آخر نسخة: النهارده 2:14 م»;
  home's hero shows «آخر نسخة 2:14 م» opposite the name.
- A sale, then the app in the background, makes a copy with no prompt; offline, the card turns amber and the copy is
  made once the phone is back online. Drive holds at most three, in the app's hidden folder; a failed upload leaves none.
- «استرجاع نسخة» lists the copies, asks to confirm, and every tab shows the restored data at once.
- `flutter analyze` and `flutter test` are clean, CI is green, a local `flutter build apk --debug` succeeds, and a phone
  backs up, restores and retries offline in both languages.

## Scope

**In:** `lib/features/backup/` (model, local and remote data sources, repository, `BackupCubit`, the card and its three
sheets, DI); `google_sign_in`, `googleapis`, `connectivity_plus`, `http`; three failures and their strings;
`AppFormat.fileStamp`; `OilApp`'s provider and lifecycle listener; the manifest's backup rules; `SettingsView.extraCards`;
home's pill; the README's Google Cloud steps; rule and doc updates; tests.

**Out:** work while the app is killed (no workmanager); a scheduled daily backup (no frame draws one, flagged); choosing,
showing, switching or signing out of the Google account (undrawn, flagged); backing up the language (hydrated storage);
thermal printing; a period picker; a schema change.

## Decisions

### D1 — A feature only the router, DI, `OilApp` and home name

`lib/features/backup/` imports no other feature. The router composes its card; DI registers it; `OilApp` provides the
app-scoped `BackupCubit`; home reads that Cubit's state for its pill (the app-scoped exception, settings D2) and
`HomeHeader` draws the pill from a value passed in. Settings stays a leaf: `extraCard` becomes `final List<Widget>
extraCards` (default `const []`), each drawn after the preferences card, `AppSpacing.s12` apart; the router passes
`[const BackupCard(), BlocProvider(create: (_) => sl<ExportCubit>(), child: const ExportCard())]`. `BackupCard` reads
the Cubit `OilApp` provides, so it needs no `BlocProvider`.

### D2 — Authorization only; no sign-in, no client id in the app

`authenticate()` needs a Web client id on Android (`getCredential` answers `MISSING_SERVER_CLIENT_ID` without
`serverClientId`); `authorize()` reads it only for offline access, which a phone-only app never asks for. So the app
never authenticates: `GoogleSignIn.instance.authorizationClient`, an account-less client, asks for
`DriveApi.driveAppdataScope` with `authorizationForScopes` (silent) and, on a tap only, `authorizeScopes` (Play services'
account picker and consent). Automatic backups never prompt. The settled `authenticate()`, Web client and
`--dart-define` constant drop out. The cost: the app never learns which account granted access, so it shows none
(flagged), and the silent call relies on Play services' default account (phone check).

A dismissed picker or consent never arrives as `canceled` on `google_sign_in_android` 7.2.17: `onActivityResult` ignores
`resultCode` and turns the `ApiException` into `API_EXCEPTION`, which the Dart side reports as `unknownError`
(`GoogleSignInPlugin.java:488–509`, `google_sign_in_android.dart:252–259`); only an intent that cannot launch is
`canceled`. `ApiException`'s message is `<status>: <message>` (play-services-basement 18.9.0), so `fromException` also
reads a description starting `SDK reported an exception: 16:`, Play's CANCELED, as `CancelledFailure` (fragile, flagged;
a phone confirms the status). Any other `GoogleSignInException` on a tap is `UnauthorizedFailure`: the
«ما قدرناش نوصل لحساب جوجل، حاول تاني» snackbar, and nothing else changes.

### D3 — Drive's hidden app folder

Copies go to `appDataFolder` under `drive.appdata`, **non-sensitive** in Google's Drive scope table ("only require basic
OAuth App Verification"); the shop cannot delete a copy by accident. A copy is `oil_<yyyy-MM-dd_HH-mm-ss>.sqlite` in
**UTC** (`AppFormat.fileStamp`): Drive's `createdTime` is UTC, Egypt's DST repeats an hour each October, and nobody sees
the name. `appProperties` carries `{'schemaVersion': '1'}` for later migrations; restore trusts `user_version` (D5).
The list is `spaces: 'appDataFolder'`, `orderBy: 'createdTime desc'`, with each copy's `size`. Uploads are resumable:
Drive caps multipart at 5 MB, which a year of sales can pass, and the file exists only once the last chunk lands, so a
failed upload never counts. After a successful upload all but the newest `BackupRepository.keptCopies` (3) are deleted;
a failed prune is ignored and the next backup prunes again.

### D4 — A copy is `VACUUM INTO`, taken without closing the database

drift_flutter opens `<getApplicationDocumentsDirectory()>/oil.sqlite` (`driftDatabase(name: 'oil')`) on a background
isolate, in `journal_mode=delete` (probed): no `-wal` or `-shm`. `db.customStatement('VACUUM INTO ?', [path])` writes a
consistent, compacted copy into the temporary directory while the app keeps its connection and its streams, then the
copy uploads and is deleted. The target must not exist and the statement cannot run inside a transaction (probed), so
each snapshot gets a fresh name and the data source calls it outside any `transaction`.

### D5 — Restore keeps the connection (candidate A)

Both candidates were probed on a background file connection like drift_flutter's. **A** keeps `AppDatabase` open:

1. The download must be exactly the copy's Drive `size` (checked by `download`) and start with the 16 bytes
   `SQLite format 3\0`, else `InvalidBackupFailure`.
2. `ATTACH DATABASE ? AS backup`, outside any transaction.
3. Validate: `PRAGMA backup.user_version` must equal `db.schemaVersion` (else `IncompatibleBackupFailure`, newer or
   older); `PRAGMA backup.quick_check` must be exactly `ok` (it reports CHECK and NOT NULL breaches, probed);
   `PRAGMA backup.foreign_key_check` must return no row (`quick_check` passes an orphan `sale_lines.sale_id`, probed);
   each of `db.allTables` must have the same column names, in order, in `pragma_table_info('<name>', 'backup')` as in
   `'main'`; `backup.settings` must hold exactly one row (the fix wave: `SettingsCubit` reads that row). Any breach is
   `InvalidBackupFailure`, before anything changes.
4. One `db.transaction`: `PRAGMA defer_foreign_keys = ON`, delete every main table, `INSERT INTO main.t SELECT * FROM
   backup.t` for each, then `UPDATE main.sqlite_sequence SET seq = max(seq, coalesce((SELECT b.seq FROM
   backup.sqlite_sequence b WHERE b.name = sqlite_sequence.name), 0))` and `INSERT INTO main.sqlite_sequence (name, seq)
   SELECT name, seq FROM backup.sqlite_sequence WHERE name NOT IN (SELECT name FROM main.sqlite_sequence)`. Deletes never
   lower `sqlite_sequence` and the inserts raise it, so the next sale id is above both the copy's and this phone's: an
   invoice number this phone already printed is never issued again (probed: 5 live sales, a 2-sale copy, the next sale
   is 6).
5. `DETACH DATABASE backup` in a `finally`; then `db.markTablesUpdated(db.allTables)`.

A failure inside the transaction rolls everything back, streams included (probed with a foreign key broken at commit,
which step 3 now catches first; the deferred check stays as the backstop). Drift does not notify streams for
`customStatement`, so step 5's call re-runs every watching query after the commit (probed: a `watch()` and a
`watchSingle()` re-emitted): `watchAll` (04, home), `watchDay`, `watchExpenses` (02), `watchMonthCustomers`,
`watchDebtors` (home, 06), `watchStatement` (07) and the settings row (`SettingsCubit`: 09, the hero, the next invoice).
One-shot reads re-read on their next open.

**B** (close, swap the file, `sl.reset()`, `initializeDependencies()`, a root key) was rejected: after `close()` every
stream completes and any query throws `StateError` (probed), so every Cubit, the router and the shell would be rebuilt
and the user dropped on home. A needs nothing above the data source.

### D6 — Automatic backups and the state they keep

`BackupCubit` is an app-scoped `HydratedCubit` (`storagePrefix` `'BackupCubit'`), a lazy singleton started by its
registration and provided in `OilApp` beside `LocaleCubit` and `SettingsCubit`. It persists `lastBackupAt`, `linked` and
`pending`; no settings column, no schema change. `linked` means this install has passed D7: it turns true when the first
tap's `copies()` finds none, on `backUpOver()` and on `restored`, and nothing clears it. It alone gates D7 and automatic
backups, so no token or network error can reopen D7 or stop a linked phone's copies for good.

- **Pending:** `db.tableUpdates()` marks `pending` on every Drift write after the database has opened (a fresh
  install's `onCreate` seed is not a change: the stream starts after a first query); a change count read before the snapshot lets
  success clear it only if no write landed meanwhile. A restore's `markTablesUpdated` marks it too, so the next
  background uploads the restored data as the newest copy (wanted: the newest copy is this phone).
- **When:** `OilApp`'s `AppLifecycleListener` calls `appPaused()` and `appResumed()`; paused, resumed or started with
  `linked` and `pending` and nothing running → a silent backup. Nothing runs while the app is killed; `pending` survives
  it.
- **Offline:** every Drive call first asks `checkConnectivity()`; `[none]` throws `NetworkFailure` before any
  authorization, and is definitive. A network that is connected but cannot reach Drive (a captive portal, DNS, prepaid
  data used up, Drive down) passes that check, since it reports the radio only, and fails as `SocketException`,
  `TlsException` or `TimeoutException`, mapped to `NetworkFailure` or `TimeoutFailure`. Both keep `pending`, set
  `health` offline (amber while `pending`) and subscribe to `watchOnline()` once per offline episode: the subscription is
  held until a backup succeeds or the Cubit closes and is never re-made by a failed retry, and each `true` it emits
  retries. Android emits the current network on listen (`ConnectivityBroadcastReceiver.java:45–89`) and the stream is
  distinct, so an episode costs at most one immediate retry (only when the radio is up, as on a captive portal), then
  one per offline→online change; the next resume or pause also retries.
- **Account problems:** a silent `null` (Play services wants the user), a second 401, or a `GoogleSignInException` while
  online is `UnauthorizedFailure`: silently, `health` failed (red), `pending` and `linked` kept, no subscription; the
  next pause or resume tries again, and a tap authorizes interactively and uploads at once, without D7.
- **Truth:** while `linked`, `start()` without `pending` reads `latest()`; a newer `createdTime` moves
  `lastBackupAt` forward, and an older one, none or a `Left` changes nothing, so another default account's empty folder
  cannot blank the pill. A backup takes its copy's `createdTime`. Offline, the hydrated value feeds the card and the pill.
- **Busy:** a tap while anything runs does nothing. Every Drive request, and each gap in a download's bytes, is limited to
  `requestTimeout` (2 minutes) → `TimeoutFailure`, so a stalled connection cannot hold the Cubit busy; the interactive
  picker has no limit.

### D7 — A new phone is asked before its first copy (flagged)

The first «نسخ دلوقتي» on an install that is not `linked` lists the copies first (`checking`, interactive). If any exist,
nothing uploads: a sheet says the account already has copies, offers «استرجاع نسخة» (the restore flow) or «نسخ الموبايل
ده» (upload anyway). None → `linked`, then the upload. A `Left` there ends `failed` with its snackbar (`CancelledFailure`
→ `idle`): no upload, `health` and `linked` unchanged. Without the question, an empty new phone's first copies would
push the old phone's last three out within three backgrounds. Dismissing the question or the picker leaves `linked`
false, so a later pause uploads nothing. Only an unlinked install's tap reaches it (D6). Android's Auto Backup is off
(Base), so a reinstall starts empty and unlinked instead of restoring a stale `oil.sqlite` and `linked: true` from
Google's device backup. The kit spec's "restore offered on first sign-in" is this; no frame draws it.

### D8 — Frame choices settled here

- **The card:** `SectionCard` over a `Column(spacing: AppSpacing.s8)`: a header `Row(spacing: AppSpacing.s10)`,
  centred, of `AppIcons.backup` (22, `AppTone.success.colors.color` in every state, as drawn) and an `Expanded` column
  of the title, `Semantics(header: true, child: Text(l10n.backupTitle, style: TS.bold15.copyWith(color:
  scheme.onSurface)))` with no `maxLines`, so 2× text wraps it rather than cutting «Google Drive», over the status line
  (`TS.medium12`); the footnote in `TS.regular12` `onSurfaceVariant`; a `Row(spacing: AppSpacing.s12)` (the frame's
  gap, about 12 against the export grid's 8) of two `Expanded` buttons: `CustomElevatedButton(variant: tonal, tone:
  AppTone.info, icon: AppIcons.backup)` «نسخ دلوقتي», then `variant: ghost, icon: AppIcons.restore` «استرجاع نسخة». At
  320 dp or 2× text a label wraps inside its equal button (flagged).
- **The status line** (undrawn but the first, flagged), first match wins: checking, backing up or an automatic run →
  «بيتنسخ دلوقتي…» and restoring → «بيسترجع النسخة…», both `onSurfaceVariant`; `health` offline and `pending` →
  `AppTone.warning.colors.color` «هيتنسخ أول ما النت يرجع»; `health` failed → `AppTone.danger.colors.color` «آخر محاولة
  نسخ ما نجحتش»; a last backup → `AppTone.success.colors.color` «آخر نسخة: {relativeDay} {AppFormat.time}»; else
  `onSurfaceVariant` «لسه ما اتعملتش نسخة».
- **Busy** disables both buttons. Only a tapped run spins: checking, `found` or backing up spins «نسخ دلوقتي»; listing,
  choosing or restoring spins «استرجاع نسخة»; an automatic run spins neither and shows only the line.
- **Outcomes** of a tap are snackbars: «اتعملت نسخة احتياطية», «اترجعت النسخة», the localized failure; a
  `CancelledFailure` says nothing. A dismissed picker whose status is not 16 shows «ما قدرناش نوصل لحساب جوجل، حاول تاني»
  (D2, flagged). Automatic backups show no snackbar, only the status line.
- **Home's pill** (`BackupStatusChip`, home-local): `AppIcons.backup` 16 and «آخر نسخة {when}» in `TS.medium12`,
  `onPrimary` on a solid `AppColors.blue700` fill, `AppRadii.pill`, padded `s12`/`s6`. `when` is `AppFormat.time` today,
  else `relativeDay`. The frame's translucent white (about 18% over `blue600`) reads about 3.5:1 under white text, under
  AA; `blue700` reads 5.69:1, as the kit spec ruled (flagged). Hidden with no backup; a pending backup adds nothing; not
  tappable (flagged).
- **Sheets** (undrawn, flagged): the copies list, the confirmation and D7's question, each on `showAppBottomSheet`. While
  `pending`, the confirmation adds «في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.»: a restore deletes rows no copy
  holds.

## Base (`lib/core/`, `lib/app/`, `android/`)

- **`core/error/failures.dart`** — `CancelledFailure`, `IncompatibleBackupFailure`, `InvalidBackupFailure`. A data
  source may throw a `Failure` it detects; `fromException` passes it through. It imports `ApiRequestError` and
  `DetailedApiRequestError` with `show` from `package:googleapis/drive/v3.dart`, which re-exports them, never from
  `_discoveryapis_commons`. `IOClient` wraps a `SocketException` in a `ClientException` that implements it
  (`io_client.dart:27`) but lets a `HandshakeException` through (`:226–228`):

  ```dart
  if (exception is Failure) return exception;
  if (exception is GoogleSignInException) {
    return exception.code == GoogleSignInExceptionCode.canceled ||
            (exception.description ?? '').startsWith('SDK reported an exception: 16:')
        ? const CancelledFailure('Authorization cancelled.')
        : const UnauthorizedFailure('Google authorization failed.');
  }
  if (exception is DetailedApiRequestError && exception.status == 401) {
    return const UnauthorizedFailure('Drive refused the token.');
  }
  if (exception is ApiRequestError) return const ServerFailure('Drive error.');
  if (exception is TimeoutException) return const TimeoutFailure('Drive timed out.');
  if (exception is SocketException ||
      exception is TlsException ||
      exception is ClientException) {
    return const NetworkFailure('No internet connection.');
  }
  ```

- **`core/presentation/utils/enum_localization.dart`** — `NetworkFailure` and `TimeoutFailure` → `networkError`;
  `UnauthorizedFailure` → `googleAccountError`; `IncompatibleBackupFailure` → `backupIncompatible`;
  `InvalidBackupFailure` → `backupInvalid`; the rest unchanged.
- **`core/utils/app_format.dart`** — `static String fileStamp(DateTime value) =>
  DateFormat('yyyy-MM-dd_HH-mm-ss', 'en').format(value.toUtc());`.
- **`core/di/dependency_injection.dart`** — `initBackup()` last, so `sl.reset()` closes `BackupCubit` first.
- **`app/app.dart`** — `BlocProvider.value(value: sl<BackupCubit>())` joins the providers; `_OilAppView` becomes
  stateful and owns `AppLifecycleListener(onPause: backup.appPaused, onResume: backup.appResumed)`, with `backup` read
  in `initState` and the listener disposed (the shape of `HomeView`'s).
- **`app/routes/app_router.dart`** passes `extraCards` (D1); **`settings_view.dart`**'s `_SettingsBody` draws `for (final
  card in extraCards) ...[const SizedBox(height: AppSpacing.s12), card]`.
- **`android/app/src/main/AndroidManifest.xml`** — `<application>` gains `android:allowBackup="false"` and
  `android:dataExtractionRules="@xml/data_extraction_rules"`; the new `res/xml/data_extraction_rules.xml` excludes
  `root`, `file`, `database` and `sharedpref` (`path="."`) under both `<cloud-backup>` and `<device-transfer>`. The
  manifest sets neither today and targetSdk is 36, so Auto Backup is on; `oil.sqlite` (drift_flutter's
  `getApplicationDocumentsDirectory()`, `native.dart:38`) and the Hive box holding `BackupCubit`'s state
  (`hydrated_cubit_config.dart`) both live in `app_flutter`, a `getDir()` folder Auto Backup copies. A reinstall would
  restore a day-old database with `linked: true`, upload it as the newest copy and prune a real one. At API 31+
  `allowBackup="false"` stops cloud backup but not device-to-device transfer (Android's docs), hence the rules. The
  language no longer survives a reinstall either; it reseeds Arabic.
- **`pubspec.yaml`** — the four packages (Packages); **`README.md`** — "Google Drive backup" (Setup).

### Kit changes

None. The tonal info button already draws «نسخ دلوقتي»'s blue icon and label; ghost draws «استرجاع نسخة».

## Backup data (`lib/features/backup/`)

- **`model/backup_copy.dart`** — `BackupCopy({required this.id, required this.createdAt, required this.size})`,
  `Equatable`, local time, `size` in bytes.
- **`data/backup_local_data_source.dart`** — `BackupLocalDataSource({required this.db, this.directory =
  getTemporaryDirectory})`; throws, never catches:
  - `Stream<void> watchChanges()` — `db.tableUpdates()`, subscribed only after a first `SELECT 1` has opened the
    database (`Stream.fromFuture(…).asyncExpand(…)`; an `async*` generator hung `sl.reset()` in app tests), and
    `int get schemaVersion => db.schemaVersion;`
  - `Future<File> snapshot()` — `VACUUM INTO` a fresh `oil_snapshot_<microseconds>.sqlite` in `directory()` (D4);
  - `Future<File> scratchFile()` — a fresh `oil_restore_<microseconds>.sqlite` path, not created;
  - `Future<void> restore(File file)` — D5's steps 1 (the header) to 5;
  - `Future<void> discard(File file)` — deletes it when it exists.
- **`data/backup_remote_data_source.dart`** — `BackupRemoteDataSource({required this.signIn, required this.connectivity,
  this.httpClient = http.Client.new, this.requestTimeout = const Duration(minutes: 2)})`, `static const scopes =
  [drive.DriveApi.driveAppdataScope]`. It imports `package:googleapis/drive/v3.dart` `as drive`: unprefixed, Drive's
  `File` hides `dart:io`'s and `file.openRead()` does not compile (probed). `signIn.initialize()` runs once, lazily
  (`_initialized ??= …`), so startup and tests never touch the channel:

  ```dart
  Future<GoogleSignInClientAuthorization> _authorize({required bool interactive}) async {
    await (_initialized ??= signIn.initialize());
    final client = signIn.authorizationClient;
    final authorization =
        await client.authorizationForScopes(scopes) ??
        (interactive ? await client.authorizeScopes(scopes) : null);
    return authorization ?? (throw const UnauthorizedFailure('Drive is not authorized.'));
  }
  ```

  Every call runs through `_withDrive(call, interactive:)`: `checkConnectivity()` reporting `[none]` throws
  `NetworkFailure` (D6); authorize; `call(drive.DriveApi(client))` over `_BearerClient(token, httpClient(),
  requestTimeout)`, closed in a `finally`, which closes the inner client and aborts a request still running. On a
  `DetailedApiRequestError` with status 401 it calls `clearAuthorizationToken(accessToken:)`, authorizes again (with
  the call's `interactive`, so a tap after a revoke reaches consent in one tap) and retries once; anything else
  rethrows. This `on … rethrow` is the one catch in a data source (flagged), since Play services may hand back a cached
  token Drive has revoked. The client, private to the file:

  ```dart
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

  It replaces `extension_google_sign_in_as_googleapis_auth`, whose `authClient` wraps `http.Client()` without
  `closeUnderlyingClient`, so closing it leaves the socket client open, and which offers no seam for a timeout. Calls:
  - `Future<BackupCopy> upload(File file, {required int schemaVersion, required bool interactive})` —
    `files.create(drive.File(name: 'oil_${AppFormat.fileStamp(DateTime.now())}.sqlite', parents: ['appDataFolder'],
    appProperties: {'schemaVersion': '$schemaVersion'}), uploadMedia: drive.Media(file.openRead(), await file.length(),
    contentType: 'application/vnd.sqlite3'), uploadOptions: drive.ResumableUploadOptions(), $fields:
    'id,createdTime,size')`, the `Media` built inside the call so a retry reopens the file;
  - `Future<List<BackupCopy>> copies({required bool interactive})` — D3's list, `$fields: 'files(id,createdTime,size)'`;
  - `Future<void> prune({required int keep})` — silent; deletes `copies.skip(keep)`;
  - `Future<void> download(BackupCopy copy, File into)` — silent; `files.get(copy.id, downloadOptions:
    drive.DownloadOptions.fullMedia)` as `drive.Media`, its stream through `.timeout(requestTimeout)` into the file; a
    length other than `copy.size` throws `InvalidBackupFailure`;
  - `Stream<bool> watchOnline()` — `connectivity.onConnectivityChanged.map((results) =>
    !results.contains(ConnectivityResult.none)).distinct()`.
- **`data/backup_repository.dart`** — `BackupRepository({required this.local, required this.remote})`, `static const
  keptCopies = 3`; streams through `guardStream`, the rest through `guard`:
  - `watchChanges()` → `Stream<Either<Failure, Unit>>`; `watchOnline()` → `Stream<Either<Failure, bool>>`;
  - `backUp({required bool interactive})` → `BackupCopy`: snapshot, `try` upload then `await guard(() =>
    remote.prune(keep: keptCopies))` (its `Left` ignored), `finally` discard the snapshot;
  - `copies()` (interactive) and `latest()` (silent, `copies.firstOrNull`);
  - `restore(BackupCopy copy)` → `Unit`: `scratchFile`, `try` `download(copy, file)` then `local.restore`, `finally`
    discard.
- **`backup_di.dart`** — `initBackup()`: both data sources (`signIn: GoogleSignIn.instance, connectivity:
  Connectivity()`) and the repository as lazy singletons; `sl.registerLazySingleton(() => BackupCubit(repository:
  sl())..start(), dispose: (cubit) => cubit.close())`.

## ViewModel

**`BackupState`** — one `final class`: `today`, `lastBackupAt`, `linked`, `pending`, `health` (`BackupHealth { ok,
offline, failed }`), `status`, `failure`, `copies`, all in `props`. `enum BackupStatus { idle, checking, backingUp,
autoBackingUp, listing, found, choosing, restoring, backedUp, restored, failed }`; `isBusy` is `checking` through
`restoring`. `copyWith` keeps every field it is not given, except that a call passing `status` also replaces `failure`
and `copies` (null and empty unless given): marking `pending` or moving `today` mid-upload keeps the running status.
`toJson` writes `lastBackupAt` (ISO 8601), `linked`, `pending`; `fromJson` returns null for a bad shape, as
`LocaleCubit`'s does, and takes `today` from `now()`.

**`BackupCubit({required this.repository, this.now = DateTime.now})`**, `if (isClosed) return;` after every await:

- `start()` — subscribes to `watchChanges()` (count, mark `pending`); then, when `linked`, a silent backup if `pending`,
  else `latest()` (D6's Truth).
- `appResumed()` — moves `today`; a silent backup when `linked` and `pending`.
- `appPaused()` — a silent backup when `linked` and `pending`.
- `backUp()` («نسخ دلوقتي») — returns while busy. Not `linked`: `checking`, `copies()`; a `Left` → `failed`
  (`CancelledFailure` → `idle`), no upload; copies exist → `found` with them; none → `linked: true`, upload. `linked`:
  upload, interactive.
- `backUpOver()` — from `found` only: `linked: true`, upload. `restoreInstead()` — from `found`: `choosing` with the
  same copies.
- `chooseCopy()` («استرجاع نسخة») — `listing`, `copies()`, then `choosing` with them, or `failed` (`CancelledFailure` →
  `idle`).
- `restore(BackupCopy copy)` — from `choosing` only: `restoring`, then `restored` (`linked: true`) or `failed`.
- `cancelRestore()` — from `found` or `choosing`: `idle`, so an equal state can open the sheets again.
- An upload: `backingUp` when tapped, `autoBackingUp` otherwise; success → `lastBackupAt` the copy's, `health` ok,
  `pending` only if a change arrived meanwhile, the online subscription cancelled, `backedUp` if tapped else `idle`. A
  `Left` never changes `linked`: `CancelledFailure` → `idle`, nothing else; `NetworkFailure` or `TimeoutFailure` →
  `health` offline, `pending` kept, `watchOnline()` subscribed unless already held, each `true` retrying silently when
  `linked`, `pending` and idle; `UnauthorizedFailure` → `health` failed when silent, unchanged on a tap; others →
  `health` failed. A tap ends `failed` with the failure; an automatic run ends `idle`.
- `close()` cancels both subscriptions.

## The card and sheets (`view/`)

- **`view/widgets/backup_text.dart`** — `String backupWhen(AppLocalizations l10n, String languageCode, DateTime at,
  {required DateTime today})` → `backupDayTime(relativeDay(…), AppFormat.time(at, languageCode))`.
- **`view/widgets/backup_card.dart`** — `BackupCard` (stateless): a `BlocListener` on `status` and the D8 card under a
  `BlocBuilder` (`buildWhen`: anything but `copies` and `failure` changed). The listener: `backedUp`, `restored` →
  `showSuccess`; `failed` → `showError(failure.localized(l10n))` unless `CancelledFailure`; `found` →
  `showFoundCopiesSheet` (`true` → `restoreInstead`, `false` → `backUpOver`, null → `cancelRestore`); `choosing` → no
  copies: `showError(backupNoCopies)` and `cancelRestore`; else `showBackupCopiesSheet`, then
  `showRestoreConfirmSheet` for the pick with the state's `pending`, `true` → `restore(copy)`, anything else →
  `cancelRestore`.
- **`view/widgets/backup_copies_sheet.dart`** — `Future<BackupCopy?> showBackupCopiesSheet(context, {required copies,
  required today})`: `AppBottomSheet(title: backupChoose, icon: AppIcons.restore, child: DividedList(children: [
  AppListTile(title: backupWhen(…), onTap: pop(copy))…]))`, newest first.
- **`view/widgets/restore_confirm_sheet.dart`** — `Future<bool?> showRestoreConfirmSheet(context, BackupCopy copy,
  {required today, required pending})`, the shape of `showStopProductSheet`: `title: restoreConfirmTitle`, `subtitle:
  backupWhen`, `AppIcons.warning`, `AppTone.warning`, `Text(restoreConfirmBody)` and, when `pending`,
  `Text(restorePendingWarning)` in `AppTone.danger.colors.color` under it; primary `backupRestore` → `true`, secondary
  `cancel` → `false`.
- **`view/widgets/found_copies_sheet.dart`** — `Future<bool?> showFoundCopiesSheet(context, BackupCopy latest, {required
  today})`: `title: backupFoundTitle`, `AppIcons.backup`, `AppTone.info`, `Text(backupFoundBody(backupWhen(…)))`, primary
  `backupRestore` → `true`, secondary `backupThisPhone` → `false`.

## Home (01) change

`HomeHeader({…, this.lastBackupAt})`: the name's `Semantics` and `BackupStatusChip({required this.at, required
this.today})` (`view/widgets/backup_status_chip.dart`, D8) sit in `SizedBox(width: double.infinity, child:
Wrap(alignment: spaceBetween, crossAxisAlignment: center, spacing: s12, runSpacing: s8))`, as `SectionHeader` does: the
hero's start-aligned `Column` gives a bare `Wrap` loose width, so it would shrink to its content and leave the pill
beside the name instead of opposite it. 2× text moves the pill under the name. `HomeView` nests a
`BlocSelector<BackupCubit, BackupState, DateTime?>(selector: (state) => state.lastBackupAt, …)` beside the settings one.

## Strings

New keys, Arabic template with descriptions and English (26):

| Key | Arabic | English |
|---|---|---|
| `backupTitle` | النسخ الاحتياطي · Google Drive | Backup · Google Drive |
| `backupLast` | آخر نسخة: {when} | Last backup: {when} |
| `backupDayTime` | {day} {time} | {day} {time} |
| `backupNever` | لسه ما اتعملتش نسخة | No backup yet |
| `backupRunning` | بيتنسخ دلوقتي… | Backing up… |
| `backupRestoring` | بيسترجع النسخة… | Restoring… |
| `backupWaiting` | هيتنسخ أول ما النت يرجع | Backs up when the internet is back |
| `backupFailedLine` | آخر محاولة نسخ ما نجحتش | The last backup didn't go through |
| `backupNote` | بيحتفظ بآخر 3 نسخ · بيكمل لوحده أول ما النت يرجع | Keeps the last 3 copies · resumes on its own when the internet is back |
| `backupNow` | نسخ دلوقتي | Back up now |
| `backupRestore` | استرجاع نسخة | Restore a copy |
| `backupDone` | اتعملت نسخة احتياطية | Backed up |
| `backupRestored` | اترجعت النسخة | Copy restored |
| `backupChoose` | اختار نسخة | Choose a copy |
| `backupNoCopies` | مفيش نسخ على حساب جوجل ده | No copies on this Google account |
| `restoreConfirmTitle` | ترجّع النسخة دي؟ | Restore this copy? |
| `restoreConfirmBody` | كل بيانات المحل اللي على الموبايل ده هتتمسح وتتبدّل ببيانات النسخة دي. | All the shop's data on this phone will be replaced with this copy's. |
| `restorePendingWarning` | في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع. | This phone has changes that aren't backed up yet; they will be lost. |
| `backupFoundTitle` | في نسخ على الحساب ده | This account already has copies |
| `backupFoundBody` | آخر نسخة: {when}. لو نسخت الموبايل ده، نسخه هتاخد مكان القديمة. | Last copy: {when}. Backing up this phone replaces the old copies. |
| `backupThisPhone` | نسخ الموبايل ده | Back up this phone |
| `backupPill` | آخر نسخة {when} | Last backup {when} |
| `networkError` | مفيش نت، اتأكد من الاتصال وحاول تاني | No internet. Check the connection and try again. |
| `googleAccountError` | ما قدرناش نوصل لحساب جوجل، حاول تاني | Couldn't reach the Google account. Try again. |
| `backupIncompatible` | النسخة دي معمولة بإصدار تاني من البرنامج | This copy was made by another version of the app. |
| `backupInvalid` | الملف ده مش نسخة سليمة | This file isn't a valid copy. |

**Reused:** `dayToday`, `dayYesterday` (through `relativeDay`), `cancel`, `loading` (the spinner), `genericError` and
`databaseError` (through `Failure.localized`). «3» in `backupNote` is `keptCopies`; a test pins them together.

## Rules and docs

| File | Change |
|---|---|
| `CLAUDE.md` | Built: `lib/features/backup/` (09's backup card, the restore sheets, automatic backups, home's pill); the four packages; Auto Backup off in the manifest; the README's Google Cloud steps; `SettingsView.extraCards`. Diagram: the remote data source is Google Drive through `googleapis`. Not built: thermal printing, a scheduled backup. The issue list gains this issue |
| `architecture.md` | `LocalDataSource` may also hold `File` and `path_provider` (`BackupLocalDataSource`). Diagram and `RemoteDataSource`: `BackupRemoteDataSource` → Drive through `googleapis` over its own bearer `http.Client` (timed out, closed per call), which owns its URLs, so "every endpoint lives in `api_constants.dart`" applies to an `ApiClient` API only and `core/network/` stays unbuilt; its one `on DetailedApiRequestError` (401 → clear, retry, rethrow); a data source may throw a `Failure` it detects (`checkConnectivity()`'s `[none]`, a short download, a bad copy). Imports: backup imports no feature; home reads the app-scoped `BackupCubit`/`BackupState`; the router passes `SettingsView.extraCards` (was `extraCard`). App-scoped: `BackupCubit`, a `HydratedCubit` |
| `state-management-patterns.md` | `BackupCubit`: a hydrated app-scoped Cubit; a tap ends in an outcome status for a snackbar, an automatic run (`autoBackingUp`) only in `health`; `linked` gates the first-backup question and automatic runs and no failure clears it; one `watchOnline()` subscription per offline episode; the restore chain (`found`, `choosing`, `cancelRestore`) follows "Confirm-then-continue"; `pending` survives a write during an upload through a change count |
| `localization.md` | Backup times: `relativeDay` and `AppFormat.time` («النهارده 2:14 م»), time alone on home's pill today; Drive file names use `AppFormat.fileStamp` in UTC and are never shown |
| `theming.md` | `BackupStatusChip` fills `AppColors.blue700` under `onPrimary` (5.69:1), not the frame's translucent white (about 3.5:1) |
| `widgets.md` | Tone meanings: an offline backup `warning`, a failed one `danger`, a done one `success` |
| `docs/review/2026-10-03-row-7-widget-audit.md` | A `BackupCard` row and a `BackupStatusChip` row beside `ExportCard`'s; `extraCard` → `extraCards` at :60 |
| kit spec | "Backup": authorization only (D2), the extension replaced by a bearer client (Packages), resumable uploads, `VACUUM INTO`, restore in place (D5), the first-backup question (D7); `extraCard` → `extraCards` at :640; the design-review items at :819 (the pill stays without a destination, flagged) and :828 (a copy choice, a destructive confirmation and the running, failed and offline lines settled here; no signed-out state, D2); feature table: the backup card and `BackupStatusChip` built |
| `README.md` | Setup (below) |

**Setup (README):** in the Google Cloud console, (1) create a project and enable the Google Drive API; (2) configure
the OAuth consent screen, External, with the scope `…/auth/drive.appdata`, in Testing with the shop's account as a test
user, and publish it before handing the phone over; (3) create an Android OAuth client for `com.flutterknights.oil` with
the debug key's SHA-1 `CD:45:19:53:0A:3F:56:E8:BB:DD:11:3F:A6:A2:5D:E5:2C:4E:93:91` (`keytool -list -v -keystore
~/.android/debug.keystore -alias androiddebugkey -storepass android`), and a second one for the release key's SHA-1
(`keytool -list -v -keystore ~/oil-upload.jks -alias upload`). No Web client, no `google-services.json`, no
`--dart-define` (D2). The phone needs Google Play services and a Google account.

## Testing

Test paths mirror `lib/`. New `test/support/backup.dart`: `sampleCopy({id, createdAt, size})`, `MockBackupRepository`,
`FakeBackupCubit extends Cubit<BackupState> implements BackupCubit` (records its intents, `push(state)`, the hydrated
members left to `noSuchMethod`), `MockGoogleSignIn`, `MockAuthorizationClient` and `MockConnectivity` (mocktail
`implements`, probed); remote tests pass `httpClient: () => recording`, a `MockClient` (`package:http/testing.dart`)
subclass that records `close()`, and a short `requestTimeout`. No test touches a channel: `BackupCubit` starts unlinked,
so widget and app tests never reach Google or connectivity.

| Test | Asserts |
|---|---|
| `test/core/error/failures_test.dart` | A thrown `Failure` passes through; `GoogleSignInException` `canceled`, and `unknownError` described `SDK reported an exception: 16: …`, → `CancelledFailure`; other `unknownError` → `UnauthorizedFailure`; `DetailedApiRequestError` 401 → `UnauthorizedFailure`, 500 → `ServerFailure`; `TimeoutException` → `TimeoutFailure`; `SocketException`, `HandshakeException` and `ClientException` → `NetworkFailure` |
| `test/core/presentation/utils/enum_localization_test.dart` (extended) | The four new mappings in ar and en |
| `test/core/utils/app_format_test.dart` (extended) | `fileStamp` of `DateTime.utc(2026, 10, 10, 9, 14)` and of its `toLocal()` → «2026-10-10_09-14-00» |
| `test/features/backup/data/backup_local_data_source_test.dart` | Over `AppDatabase(NativeDatabase(File(…)))` in a temp dir: a snapshot holds the rows and `user_version` 1, two never collide; `watchChanges` emits on a write, not on a snapshot; restore replaces every table and the settings row, `foreign_key_check` is empty, the next sale id is above both the copy's and the live database's last, a `watch()` re-emits, `backup` is detached; a copy with an orphan `sale_lines` row → `InvalidBackupFailure` before the transaction, rows and `sqlite_sequence` unchanged; `user_version` 2 → `IncompatibleBackupFailure`, unchanged; a CHECK breach (written with `ignore_check_constraints`) → `InvalidBackupFailure`; a missing column, or a missing table (its empty `pragma_table_info`), → `InvalidBackupFailure`; a text file → `InvalidBackupFailure` before `ATTACH`; `discard` |
| `test/features/backup/data/backup_remote_data_source_test.dart` | `initialize` once; `checkConnectivity` `[none]` → `NetworkFailure` before `authorizationForScopes` is called; silent null → `UnauthorizedFailure`, `authorizeScopes` only when interactive; every request carries `Authorization: Bearer <token>`; upload is resumable (POST `uploadType=resumable` with `parents` `appDataFolder`, the UTC name, `appProperties`; PUT chunks, 308 between) and returns the copy; `copies` asks `spaces`, `orderBy`, `size` and maps local times; `prune(keep: 3)` deletes the fourth and fifth, nothing with three; `download` writes the bytes (the fake media answer carries a `content-type`), a body shorter than `size` → `InvalidBackupFailure`; a request that never answers → `TimeoutException`; a 401 clears the token, re-authorizes with the call's `interactive` and retries once, a second 401 throws; the inner client closed after every call, failed or not; `watchOnline` maps `[none]`/`[wifi]`, distinct |
| `test/features/backup/data/backup_repository_test.dart` | `Right`/`Left` per method; the snapshot and the download deleted on success and failure; a failed upload never prunes; a failed prune is still `Right`; `restore` hands `download` the copy |
| `test/features/backup/view_model/backup_cubit_test.dart` | Hydration round trip (`lastBackupAt`, `linked`, `pending`) and a bad shape; a change marks `pending`; paused with `linked` and `pending` → one upload in `autoBackingUp`, without either → none; success clears `pending`, a write during it keeps `pending` and the running status; a silent `NetworkFailure` → `health` offline, `pending` and `linked` kept, one subscription; `watchOnline` emitting `true` at once with the retry failing again → exactly one retry and still one subscription, then `false`, `true` → one more; success cancels it; `TimeoutFailure` the same; a silent `UnauthorizedFailure` → `health` failed, `pending` and `linked` kept, no subscription, the next pause tries again; a tap after it → `backingUp` and an interactive upload, no `checking`; a tap → `backingUp` then `backedUp`, a second tap while busy calls nothing; a tap's `UnauthorizedFailure` → `failed`, `health` unchanged; cancelled → `idle`, `health` unchanged; the first unlinked tap with copies → `checking`, `found`, no upload; with none → `linked`, upload; its `copies()` `Left` → `failed`, no upload, `linked` false, `health` unchanged; a dismissed question or a cancelled restore keeps `linked` false and a later pause uploads nothing; `backUpOver` (`linked`), `restoreInstead`; `chooseCopy` → `listing`, `choosing`, or `failed`; `restore` → `restoring`, `restored` (`linked`); `Left` → `failed`; `cancelRestore`; resume moves `today` and backs up a pending, linked install; `start` reads `latest` when linked and not pending: a newer copy moves `lastBackupAt`, an older one, none or a `Left` changes nothing; closed mid-call emits nothing; `close` cancels; `keptCopies` is 3 and `backupNote` says «3» |
| `test/features/backup/view/widgets/backup_card_test.dart` | Fake Cubit: the title (a header), footnote and both buttons with their icons; the header icon green in every state; each status line, its text and colour («آخر نسخة: النهارده 2:14 م» green, «امبارح», running, automatic, restoring and never grey, amber, red); taps call `backUp`/`chooseCopy`; busy disables both and spins the tapped one, `autoBackingUp` spins none; snackbars per outcome and none when cancelled; `found` and `choosing` drive the sheets to `restoreInstead`, `backUpOver`, `restore(copy)` and `cancelRestore`; no copies → «مفيش نسخ على حساب جوجل ده»; ar and en; 320 dp and 2× without overflow, the title wrapped, not cut; `expectMeetsGuidelines` |
| `test/features/backup/view/widgets/backup_sheets_test.dart` | The copies sheet lists newest first and pops the tapped copy; the confirmation pops `true`/`false` and shows «في تغييرات على الموبايل ده…» only with `pending`; the question pops `true`/`false`; ar and en; `expectMeetsGuidelines` |
| `test/features/backup/backup_di_test.dart` | Data sources, repository and `BackupCubit` shared; `sl.reset()` closes the Cubit |
| `test/features/home/view/widgets/home_header_test.dart` (updated) | The pill shows «آخر نسخة 2:14 م» today and «آخر نسخة امبارح»; none without `lastBackupAt`; at 1× in ar and en the pill's end edge meets the hero's end padding, opposite the name; at 2× it moves under the name |
| `test/features/home/view/home_view_test.dart` (updated) | `FakeBackupCubit` provided; the pill follows a pushed `lastBackupAt` |
| `test/features/settings/view/settings_view_test.dart` (updated) | `extraCards` in order after the preferences card, before the gallery row; empty adds nothing |
| `test/app/routes/app_router_test.dart` (updated) | `pumpRouter` provides `sl<BackupCubit>()`; 09 shows `BackupCard` above `ExportCard`; the export and gallery cases `ensureVisible` first |
| `test/app/app_shell_test.dart` (extended) | `BackupCubit` is a shared singleton; with a `FakeBackupCubit` in `sl`, a paused and a resumed lifecycle reach `appPaused` and `appResumed` |
| `test/app/theme/color_contrast_test.dart` (extended) | `white` on `blue700` ≥ 4.5 (5.69) |

Before the PR: `flutter analyze`, `flutter test`, `flutter build apk --debug`, a whole-branch review in `docs/review/`,
and on a phone after the Cloud setup: back up in both languages, a sale then background, airplane mode then reconnect,
restore an older copy with 02 and 06 open, a second install reaching D7's question, and the phone checks in Packages.

## Review focus

The five inputs most likely to bite a user:

1. **A new or wiped phone:** its first «نسخ دلوقتي» must ask before uploading; «نسخ الموبايل ده» and automatic copies
   then push the old ones out, three at most. No token or network error reopens the question, and a reinstall starts
   empty and unlinked (Auto Backup off).
2. **Restore with live tabs:** every tab redraws the copy's data; the next invoice number never repeats one this phone
   printed; a broken, short or newer copy changes nothing and says why; with `pending`, the confirmation warns.
3. **Offline and stale tokens:** airplane mode keeps `pending` and turns the line amber; reconnecting backs up once; a
   connected network that cannot reach Drive retries once, then waits for a change; a revoked token is cleared and
   retried once, then the line turns red until a tap.
4. **A write during an upload:** a sale saved while a copy uploads stays `pending` for the next background.
5. **Backgrounding:** a silent upload frozen or killed leaves no copy (resumable) and retries on the next resume; a
   stalled request gives up after two minutes instead of holding the card busy.

## Risks

- **One phone per account:** two phones interleave their copies and the pill shows the other phone's last copy.
- **A full Drive** answers 403 and shows `genericError`; leftover snapshots from a killed process sit in the cache
  until Android clears it. An offline pause still runs one `VACUUM INTO` before the connectivity check refuses (cheap,
  and pause and resume are the user's, not a loop). A copy corrupted on Drive past its header fails `quick_check` with an
  error, not a row, and shows `genericError`.
- **The cancel check** reads Play's status 16 from a message (D2); if a phone shows another code, a dismissed picker
  shows «ما قدرناش نوصل لحساب جوجل، حاول تاني» and nothing else changes.
- **Flagged to the design owner:** authorization without a visible account, no sign-out or switch (D2); the status
  lines, including the red one that waits for a tap, the snackbars, the three sheets and the confirmation's pending
  warning (D7, D8); a dismissed picker that may show the account error; the solid pill, hidden with no backup, not
  tappable; no scheduled backup; wrapped labels at 320 dp; a restore making the next copy.

## Packages

Probed 2026-10-10 in a scratch package holding the repo's `pubspec.yaml` (assets dropped) and `pubspec.lock`, Flutter
3.44.6 / Dart 3.12.2.

**Verified by resolution, source or probe**

- `flutter pub add google_sign_in googleapis connectivity_plus http` resolves `^7.2.0`, `^17.0.0`, `^7.3.2`, `^1.6.0`;
  the lock diff **changes no locked version** and adds 12: `google_sign_in` 7.2.0 (`_android` 7.2.17, `_ios` 6.3.6,
  `_web` 1.1.3, `_platform_interface` 3.1.0, `google_identity_services_web` 0.3.3+1); `googleapis` 17.0.0
  (`_discoveryapis_commons` 1.0.8); `connectivity_plus` 7.3.2 (`_platform_interface` 2.1.0, `nm` 0.6.0 and `dbus` 0.8.0,
  Linux only). `http` stays 1.6.0 and becomes direct. The settled `extension_google_sign_in_as_googleapis_auth` 3.0.0 is
  dropped, and with it `googleapis_auth` 2.3.4 and `google_cloud` 0.5.0: its `authClient` returns
  `gapis.authenticatedClient(http.Client(), credentials)` (`lib/…:33`) with `closeUnderlyingClient` left at `false`
  (`googleapis_auth` `auth_functions.dart:58`), so every call would leak an `IOClient`, and it has no timeout seam. With
  it, the settled four resolved too, adding 15 and changing nothing locked.
- `_BearerClient` over `MockClient`: the header reaches the resumable POST and each 1 MB chunk PUT; `close()` reaches
  the inner client; a request that never answers and a stalled download both surface as `TimeoutException`, unwrapped
  by `googleapis`.
- `authenticate()` needs `serverClientId` (`GoogleSignInPlugin.java:216–224`); `authorize()` does not (`:386–395`);
  `init` reads it from `default_web_client_id` or leaves it null (`:199–208`). Any failure of the authorize task is
  `AUTHORIZE_FAILURE`, a runtime exception or a failed consent result `API_EXCEPTION`, both `unknownError`; a silent call
  needing the user returns null (`:449–461`, `:488–509`, `google_sign_in_android.dart:248–259`). `ApiException`'s
  message is `<status>: <message>` (`javap`, play-services-basement 18.9.0). `google_sign_in` exports
  `GoogleSignInException` and its codes.
- `drive.appdata`: "Non-sensitive … only require basic OAuth App Verification" (Drive scope guide). Testing-mode
  external apps get refresh tokens "expiring in 7 days" (OAuth 2.0 guide).
- Drive against `MockClient`: a resumable `create` POSTs `…/files?uploadType=resumable` with `parents` and
  `appProperties`, then PUTs 1 MB chunks (308 between, the file JSON last); `list` sends `spaces` and `orderBy` and
  parses `createdTime` as UTC; a media `get` needs a `content-type`; a 401 is `DetailedApiRequestError(status: 401)`;
  the root URL is the library's default. Drive caps multipart at 5 MB (upload guide). Unprefixed, `drive/v3.dart`'s
  `File` hides `dart:io`'s (`undefined_method` on `openRead`, `length`); `drive/v3.dart` re-exports `ApiRequestError`,
  `DetailedApiRequestError`, `Media`, `ResumableUploadOptions` and `DownloadOptions`.
- `IOClient.send` wraps only `SocketException` and `HttpException` (`http` 1.6.0 `io_client.dart:226–228`); a
  `HandshakeException` propagates.
- `connectivity_plus`: `onListen` registers the default-network callback and sends the current types at once
  (`ConnectivityBroadcastReceiver.java:45–89`); `onConnectivityChanged` is one cached broadcast stream that listens
  natively again after its last listener cancels, and `Connectivity` applies `distinct` per subscription.
- mocktail mocks `GoogleSignIn`, `GoogleSignInAuthorizationClient` and `Connectivity` through `implements`.
- SQLite 3.53.4 (bundled) under `flutter test`, on `NativeDatabase.memory()` and a `createBackgroundConnection` file,
  over a four-table Drift probe schema with FKs, AUTOINCREMENT and CHECKs: D4's and D5's results above; errors arrive
  as `DriftRemoteException` on the background connection ("output file already exists", "cannot VACUUM from within a
  transaction", "FOREIGN KEY constraint failed" (787), "file is not a database" (26)); `foreign_keys` stays 1 after a
  restore; `quick_check` returns «CHECK constraint failed in t». With the system `sqlite3` 3.54.0: `PRAGMA
  backup.foreign_key_check` names an orphan row `quick_check` calls `ok`, and step 4's `sqlite_sequence` statements leave
  the next id at 6 after a 2-sale copy over 5 live sales.
- **Android:** `google_sign_in_android` needs minSdk 24 (= `flutter.minSdkVersion`), `compileSdk` 36, JVM 17, and pulls
  `play-services-auth` 21.6.0, `androidx.credentials` 1.6.0 and `googleid` 1.2.0: the phone needs Google Play services.
  It applies no Kotlin plugin over Kotlin sources, like the locked `url_launcher_android` 6.3.33; with
  `android.builtInKotlin=false`, Flutter's Gradle plugin applies `kotlin-android` (2.3.20, from the root) to such a
  module (`FlutterPluginUtils.kt:600–645`). `connectivity_plus` is Java, minSdk 21. Their manifests add `INTERNET` and
  `ACCESS_NETWORK_STATE`; Gradle files do not change. The app's manifest gains the backup rules (Base): it sets neither
  `allowBackup` nor `dataExtractionRules` today, and `app_flutter` is `PathUtils.getDataDirectory` (path_provider_android
  `PathProviderPlugin.java:57–58`), a `getDir()` folder.

**Only on a phone**

The debug APK build under AGP 9.0.1 and its manifest merge (the plan's local build proves both); the Cloud setup with
the debug SHA-1; the picker, consent and silent re-authorization (several accounts); the status a dismissed picker or
consent returns (16 expected); silent authorization in airplane mode more than an hour after the last token
(`NetworkFailure` from the connectivity check expected); a Testing-mode grant after a week; an upload interrupted by
backgrounding or airplane mode; `onConnectivityChanged` on reconnect; a restore over a real `oil.sqlite` with open tabs;
a reinstall over an install Google had backed up starting empty and reaching D7's question; device-to-device transfer
leaving the data behind (the backup agent parses `data_extraction_rules.xml` on the device, so a wrong `domain` or
`path` shows only there, never in the build).
