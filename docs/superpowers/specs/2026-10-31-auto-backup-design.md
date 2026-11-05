# Automatic backup — Design

**Date:** 2026-10-31
**Status:** Draft, written overnight while the user slept. Option A is built on branch
`overnight/cost-validation-e2e-backup` (uncommitted). Options B–D wait for the user.
**Request:** "the app doesn't take any backup automatically and I want it to."
**Builds on:** `2026-10-10-google-drive-backup-design.md` (D2 authorization only, D6 automatic backups, D7 the first-backup
question, and its **Out** line: no workmanager, no scheduled daily backup).

## What exists today (read from the code, not assumed)

`BackupCubit` (`lib/features/backup/view_model/backup_cubit.dart`) already backs up by itself, under three conditions:

1. **`linked` is true.** It turns true only after the first tap on «نسخ دلوقتي» in Settings (09) passes D7, or after a
   restore. A fresh install is unlinked and stays unlinked until someone finds that button.
2. **`pending` is true:** something was written since the last copy.
3. **The app is alive:** `start()` at launch, `appPaused()` and `appResumed()` from `OilApp`'s `AppLifecycleListener`,
   plus one retry per offline→online change. Nothing runs while the app is killed.

So on a phone where nobody tapped «نسخ دلوقتي», no backup ever runs, and nothing on home says so: `HomeHeader` hides the
pill while `lastBackupAt` is null. That matches "the app doesn't take any backup automatically". Once linked, every
background or resume after a change uploads silently. That path was not touched.

Two more ways the same symptom appears, which no code change fixes:

- The Google Cloud setup in the README is missing for the APK's signing key (the release SHA-1 needs its own Android
  OAuth client). «نسخ دلوقتي» then fails, `linked` never turns true, and nothing automatic follows.
- Silent authorization fails later (consent revoked, the default account changed). `health` turns `failed` and the
  copies stop. Only the Settings card's status line shows it («آخر محاولة نسخ ما نجحتش»).

## Options

| | What | Protects against | Cost and risk | Status |
|---|---|---|---|---|
| **A** | Home's pill always shows the backup state, including "off" and "failing", and a tap opens Settings, where «نسخ دلوقتي» links it | Never-linked installs and silently failing ones going unnoticed | Small, widget-tested, no new package | **Built** |
| **B** | A scheduled daily backup while the app is closed (`workmanager`, a background isolate opening `AppDatabase`, silent Drive authorization without an Activity) | A phone lost on a day the app was never backgrounded after a change | New native dependency. Silent `authorizationForScopes` from a headless engine is unproven, and this emulator has no Google account to prove it. Needs a real phone | Not built |
| **C** | A rolling on-phone copy (`VACUUM INTO` app-specific external storage, keep 7) needing no Google account | A corrupt database or a bad restore; works with no Cloud setup | Copies die with an uninstall or a lost phone; needs a restore-from-file UI | Not built |
| **D** | Ask once, proactively: after the first sale, a sheet «تحب البيانات تتنسخ لوحدها على Google Drive؟» runs the same link flow | Owners who never open Settings | The D7 sheets live in `BackupCard`'s listener; this needs that listener lifted to the shell | Not built |

**Recommendation:** ship A now. Decide on D next; it is the most "automatic" of the four and needs no new package. Try B
only on a real phone with a real account. C is cheap insurance, but it does not replace Drive.

## Option A (built)

### D1 — The pill states

`HomeHeader` takes the backup state instead of only `lastBackupAt`. `BackupStatusChip` always shows, and draws the
first row that matches:

| State | Pill |
|---|---|
| not `linked` | «فعّل النسخ» |
| `linked`, no backup yet, `health` ok (a dismissed first upload, or linked by a restore) | «فعّل النسخ» |
| `linked`, no backup yet, `health` offline or failed | «النسخ واقف» |
| `linked`, `health` failed, `pending` | «النسخ واقف» |
| `linked`, `lastBackupAt` set | «آخر نسخة {when}» (unchanged) |

The fill stays `AppColors.blue700` under `onPrimary` (5.69:1, already pinned by `color_contrast_test.dart`), so nothing
new needs a contrast decision. An `offline` health keeps «آخر نسخة …»: the Cubit already retries when the network
returns. A failed run with nothing unsaved keeps it too: the last copy holds everything. With no copy yet a failure
reads «النسخ واقف»: `_upload` sets `linked` before it awaits, so a first upload that times out leaves a linked install
with nothing on Drive, and hiding the pill there would hide the never-backed-up case this option exists for.
`BackupCubit` now hydrates `health` beside `lastBackupAt`, `linked` and `pending` (a state stored before it, or an
unknown value, reads `ok`), so that install keeps «النسخ واقف» across a relaunch until a backup succeeds. A good
restore sets `health` back to `ok`, so a failure from before the restore no longer shows.

The backup card on Settings still reads «آخر محاولة نسخ ما نجحتش» whenever `health` is failed: the card reports the
last run, the pill only whether anything is at risk. The two switches stay separate on purpose (simplify review).

### D2 — A tap opens the backup card

The pill is a button that goes to the Settings tab (`AppRoutes.settingsPath`), where the backup card is. The
pill does not start a backup itself: D7's sheets and the snackbars live in `BackupCard`'s listener, which only exists on
Settings. This settles the backup spec's flagged "the pill stays without a destination".

### D3 — Tap target

The pill keeps its look, but its hit area meets the 48 dp guideline (`expectMeetsGuidelines`) and it carries button
semantics. The hero row may grow a few pixels to make room. As `CustomSegmentedControl`'s segments do, it takes Tab
and Enter through `FocusableActionDetector` and draws its focus as an `onPrimary` ring on the pill itself, with no ink
outside it.

### Strings

| Key | ar | en |
|---|---|---|
| `backupPillOff` | فعّل النسخ | Turn on backup |
| `backupPillFailed` | النسخ واقف | Backup stopped |

### Testing

Widget tests for each pill state, the tap going to Settings, and the guidelines check. The existing home tests keep
passing. Real Drive behavior is untestable without an account.

## Revision — saved changes show, and copy soon after (2026-10-31, the owner's call)

The owner, after the PR opened: "this state doesn't work or doesn't give feedback on the screens". It worked: every
write set `pending`. But no screen drew it, and a copy waited until the app was left. The owner chose to show it and
to copy soon after a save.

- **The pill gains two states.** «بيتنسخ…» while an upload runs (`BackupState.isUploading`: `backingUp` or
  `autoBackingUp`). «في انتظار النسخ» while changes wait and nothing failed, offline included, since the Cubit retries
  on its own. The first matching row now reads:

  | State | Pill |
  |---|---|
  | not `linked` | «فعّل النسخ» |
  | an upload runs | «بيتنسخ…» |
  | no backup yet, `health` offline or failed | «النسخ واقف» |
  | `health` failed, `pending` | «النسخ واقف» |
  | `pending` | «في انتظار النسخ» |
  | no backup yet | «فعّل النسخ» |
  | `lastBackupAt` set | «آخر نسخة {when}» |

  A restore on an install with no copy of its own now reads «في انتظار النسخ», not «فعّل النسخ»: the restore links it,
  and its tables changed. Home's hero redraws when `isUploading` flips; any other status change leaves it alone.
- **The card adds «في تغييرات لسه ما اتنسختش»** under its status line, in `onSurfaceVariant`. It shows while a linked
  install has changes waiting, nothing runs, and it is not offline: the offline line already says
  «هيتنسخ أول ما النت يرجع».
- **A copy starts 30 seconds after the last change** (`BackupCubit.quiet`, injectable as `debounce` for tests). Each
  change on a linked install restarts the timer. When it fires during an upload or a restore it waits another 30
  seconds, so a change made mid-upload is copied once that upload ends. `close()` cancels it. Leaving the app,
  coming back and starting it still back up at once. A restore that ends with changes waiting starts the timer
  itself: on an install it links, the restore's own changes arrive while it is still unlinked.

| Key | ar | en |
|---|---|---|
| `backupPillWaiting` | في انتظار النسخ | Backup waiting |
| `backupPillRunning` | بيتنسخ… | Backing up… |
| `backupUnsaved` | في تغييرات لسه ما اتنسختش | Some changes aren't backed up yet |

The waiting label first read «مستني النسخ». The owner asked for more generic wording and chose «في انتظار النسخ».

## Revision — an upload survives leaving the app (2026-10-31, the owner's call)

The owner asked: "if we're in the middle of a backup upload and we terminate or put the app in the background, will it
still work?" Checked against the code, the packages and AOSP, an upload in flight died three ways:

- **Background.** About 60 s after leaving, the "previous app" becomes cached, and Android 14+ freezes it about 10 s
  later and tears down its sockets. Opening another app first shortens that to about 10 s.
- **Back on the root screen** (Android 15 and older). `SystemNavigator.pop` finishes the activity, and `FlutterActivity`
  destroyed the engine it made, Dart isolate and upload included.
- **A swipe from recents.** It kills a process that has no foreground service.

Nothing broke: Drive keeps no half copy, `pending` survives, and the next launch uploads again. But each kill left a
full snapshot in the cache folder. The owner chose to keep the app alive while an upload runs.

- **One engine per process.** `MainActivity.provideFlutterEngine` hands every activity the same `FlutterEngine`, and
  `shouldDestroyEngineWithHost` is false, so closing the screen never ends Dart. A relaunch attaches to the running
  engine and shows the screen it left. Plugins register once, in the engine's constructor; the WhatsApp channel rebinds
  to each activity in `configureFlutterEngine` and unbinds in `cleanUpFlutterEngine`. Dart sends whether it handles
  back (predictive back on Android 16+) and the recents title only when they change, and each activity keeps its own,
  so `MainActivity` remembers the last of each and replays them on every new activity; otherwise back on a pushed
  screen would leave the app after a relaunch.
- **A foreground service while an upload runs and no screen shows.** `BackupKeepAlive` (`OilApp`'s
  `MaterialApp.router` builder) tells Android `isDue` (linked, changes waiting, nothing in progress) and `isUploading`
  on `com.flutterknights.oil/backup`, once on mount, on each language change and whenever either flips.
  `MainActivity.onStop` starts `BackupService`, a `dataSync` foreground service, while an upload runs, or holds it for
  10 s when one is due, since `appPaused()` starts it a moment later. While the app is away, an upload that succeeds
  with changes still waiting (a save during the upload) starts the next one at once. Whenever an upload ends with
  changes waiting the service holds 10 s for the next: the follow-up after a success, or an immediate retry when a
  timeout leaves the network up; after any other failure it simply lapses. It stops when no upload follows or a
  screen shows again. It holds a partial wake lock, for 10 minutes at most, and
  stops on `onTimeout`. Its notification reads «النسخ الاحتياطي · Google Drive» / «بيتنسخ دلوقتي…», and a tap opens
  the app. The app neither declares nor asks for the notification permission, so on Android 13+ the notice stays out
  of the shade and Android lists the service in its own running-apps panel; the service runs either way.
- **Leftovers.** A new snapshot or restore file first deletes every `oil_snapshot_*` and `oil_restore_*` file a killed
  run left, `-journal` files included. Backup and restore never overlap (`isBusy`), so nothing in use is deleted.

What still stops an upload: Force stop, an upload that starts while the app is already in the background (Android
refuses the service then, and the upload runs as before), and a phone maker's own task killer. A restore is not kept
alive. Silent authorization
needs no activity (`google_sign_in_android` uses the application context when it does not prompt).

## Questions for the user

1. Is the Google Cloud OAuth client set up for the APK the shop actually runs (the debug SHA-1 for a debug APK, the
   release SHA-1 for a release one)? Without it, nothing automatic can ever start.
2. Do you want D, a one-time "turn on automatic backup?" question after the first sale?
3. Is a daily copy while the app is closed (B) worth a new native package, given it needs testing on the shop's phone?
4. Should `BackupCubit` set `linked` only after a successful upload or a restore? Today it turns true before the first
   upload awaits; with `health` hydrated the pill already says «النسخ واقف» when that upload fails, so this is tidiness,
   not a hole.

## Calls made overnight (check these)

- **Shorter copy.** The first strings, «فعّل النسخ الاحتياطي» (152 dp) and «النسخ الاحتياطي ما نجحش» (175 dp), did not
  fit beside «محل الجنزوري للزيوت» on a 360 dp phone, so the pill dropped between the name and the date. They are now
  «فعّل النسخ» and «النسخ واقف». A longer shop name still wraps the pill under it, as «آخر نسخة …» always did.
- **The hero grows** from 86 dp to 104 dp, because the 48 dp target sits in the name's row. The pill now always shows,
  so this is permanent.
- **`health` is hydrated** (D1), and a good restore resets it: the two changes to `BackupCubit`.
- **No hidden state** (D1, after the code review): a linked install with no copy and nothing failed reads «فعّل النسخ»,
  and «النسخ واقف» shows only while changes wait or no copy exists.
- **No ripple:** the pill takes a press like `CustomSegmentedControl` does, with a focus ring and no ink.

## Out

Background work while the app is killed (B), local copies (C) and the proactive question (D) all wait for the answers
above.
