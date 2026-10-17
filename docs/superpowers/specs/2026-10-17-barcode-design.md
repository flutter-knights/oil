# Barcode — Design

**Date:** 2026-10-17
**Status:** Draft for review (open questions settled with the recommended answer, per the workflow brief; each "my
call" awaits the user's review). Builder-checked against the code on 2026-10-17: see "Builder check" at the end.
**Issue:** #28 · branch `28-barcode-scan-into-a-sale-line-and-onto-a-new-product-03b-05` · PR → `main`
**Source design:** none. No frame draws a barcode field, a scan button or a scanner (flagged)
**Builds on:** `2026-10-04-data-layer-and-products-design.md` (D3, D4, D7), `2026-10-08-sales-and-expenses-design.md`
(D7, D9, D11, 03b), `2026-10-09-settings-design.md` (05's `start()`), `2026-10-10-google-drive-backup-design.md`
(D5's column check)

## Intent

Pick a product by its barcode instead of searching for it. New product (05) records a product's barcode, from the
camera or typed in. The add-item sheet (03b) picks the product with a scanned barcode or a typed one, so a USB or
Bluetooth scanner works too.

**Success:**

- On 05, «امسح الباركود» opens the camera and fills «الباركود». Saving a second product with the same barcode shows
  «الباركود ده على منتج تاني» under the field and saves nothing.
- On 03b, the scan button picks the product with its price and «متاح: …». An unknown barcode shows «مفيش منتج
  بالباركود ده» and leaves the picker empty. A typed barcode lists the product, and Enter picks it.
- If the camera is refused, the scanner shows «مفيش إذن للكاميرا», and «اكتبه بإيدك» goes back to the field, which
  still takes typing.
- `flutter analyze` and `flutter test` are clean and CI is green. On a phone (the issue's acceptance): scan a product on
  05, scan it into a sale on 03b, then deny the camera and type the barcode by hand.

## Scope

**In:**
- `mobile_scanner` and the scanner surface in `core/`.
- A `barcode` column on `products`, with the model, draft and data source carrying it.
- 05's barcode field and duplicate check.
- 03b's scan button, barcode search and Done.
- `AppAutocompleteField.onSubmitted`.
- Two `FieldError`s, four icons, strings in both languages, rule and doc updates, and tests.

**Out:**
- Looking a barcode up online.
- Adding or changing the barcode of an existing product: no screen edits a product.
- Creating a product from 03b.
- Scanning or barcode search anywhere else: 04's search, 03's customer field, the debts screens.
- Several barcodes per product, and scanner settings.
- A barcode on 04's tiles, on the invoice or in the export's «المخزون».
- Opening the phone's settings from the denied state.
- Scanning a photo (`analyzeImage`), and QR or other 2D codes.
- A migration.

## Decisions

### D1 — `mobile_scanner` ^7.4.2, like every other dependency

The issue asks for an exact pin "as the repo pins", but the repo does not pin exactly: every versioned `pubspec.yaml`
line has a caret (`^7.3.2`, `^5.15.1`), and only `pubspec.lock` holds exact versions. That premise was wrong, so the
exact pin is withdrawn (amended 2026-10-17, on the orchestrator's ruling): `mobile_scanner: ^7.4.2`, like every other
line, and the committed `pubspec.lock` holds 7.4.2. The lock is what keeps CameraX and ML Kit from moving under the
app; a newer version arrives only through a deliberate `pub upgrade`, as for every other plugin. 7.4.2 is the newest
release, resolves with no locked version changed, and fits the app's Android setup (Packages).

### D2 — The camera permission is in the app's manifest

As the brief decided, the app's `AndroidManifest.xml` declares `<uses-permission android:name="android.permission.CAMERA" />`,
before `<application>`. `mobile_scanner`'s own manifest declares the same permission and `<uses-feature
android:name="android.hardware.camera" android:required="false"/>`, and Android merges both. The merged manifest is
the same either way. The app's line keeps the permission visible where the app declares its other platform needs
(the `tel` `<queries>`), and it does not depend on the plugin's manifest. No `<uses-feature>` is added: the plugin's
`required="false"` already keeps the app installable on a phone without a camera.

At runtime, `start()` reads the authorization and asks for it when it is missing. A refusal surfaces as
`MobileScannerErrorCode.permissionDenied` through `MobileScanner.errorBuilder`.
- Denied (including "don't ask again", where Android stops showing the dialog): «مفيش إذن للكاميرا» and «اسمح للبرنامج
  يستخدم الكاميرا من إعدادات الموبايل، أو اكتب الباركود بإيدك».
- Any other error (no camera, `unsupported`, `genericError`): «الكاميرا مش شغالة».
- In both states a «اكتبه بإيدك» button closes the scanner. The back button in the app bar does too.
- Nothing in 05 or 03b depends on the camera, so typing always works.

### D3 — One seam, `scanBarcode`, passed in as a constructor argument

`Future<String?> scanBarcode(BuildContext context)` opens the scanner and returns the first barcode it reads, trimmed.
It returns null when the scanner is closed, denied or broken.

Views reach it through a parameter whose default is the real function, typed `typedef BarcodeScan = Future<String?>
Function(BuildContext context)`. There are two such parameters: `NewProductView({super.key, this.scan = scanBarcode})`
and `showSaleLineSheet(…, {BarcodeScan scan = scanBarcode})`, which hands its value to `_SaleLineSheet`. The route
builder stays `const NewProductView()`, and `NewSaleView` calls the launcher unchanged. A test passes `scan: (_) async
=> '6221234567890'`, so a feature test never builds the plugin's widget.

**My call:** the repo already injects platform seams this way: `BackupLocalDataSource(directory =
getTemporaryDirectory)` and `BackupRemoteDataSource(httpClient = http.Client.new)`. Two alternatives were rejected:
- **GetIt.** A function kept in `sl` would be resolved either inside a widget, against architecture.md's "resolve at
  the boundary", or at the boundary and then passed down anyway. That is this decision plus a registration.
- **An overridable top-level.** Every test would mutate global state and have to restore it.

### D4 — The scanner is a full-screen dialog in `core`

Products and sales both open it, so it lives in `core/`, not in a feature. It is not a kit widget: a gallery entry would
start the camera in debug builds. It sits beside `launchExternalUri` as **`lib/core/presentation/utils/barcode_scanning.dart`**:

```dart
Future<String?> scanBarcode(BuildContext context) => showDialog<String>(
  context: context,
  useSafeArea: false,
  builder: (_) => const Dialog.fullscreen(child: _BarcodeScanner()),
);
```

**Why not a GoRoute.** It is a dialog on the root navigator, not a GoRoute, because it returns a value to the field that
opened it, and 03b opens it from a sheet. It is opened the way a sheet launcher is: pageless, from a page or a sheet,
popped with its value. A probe confirmed that a dialog opened from inside `showAppBottomSheet` pops once and leaves the
sheet with its Cubit and controllers (Packages). A `/scan` GoRoute pushed from a pageless sheet would rely on how the
Navigator orders pages around pageless routes. The rule against `Navigator.push(MaterialPageRoute(…))` is kept.

**`_BarcodeScanner`** (stateful) owns `MobileScannerController(formats: _linear)` and disposes it. It builds
`AppScaffold`:
- **Title and subtitle:** title `scanBarcode`, subtitle `scanHint`.
- **Back:** `AppScaffold`'s back button pops `null`. It mirrors in RTL, as every screen's does.
- **Actions:** the torch.
  - It is a `ValueListenableBuilder` on the controller. The button is hidden while `torchState` is `unavailable`, which
    is its value until the camera runs, and stays so on a camera without a flash.
  - Otherwise it is `CustomIconButton(style: outlined)`: `AppIcons.torch` with «شغّل الفلاش», or `AppIcons.torchOff`
    with «اقفل الفلاش» while it is `on`.
  - `onTap` is `toggleTorch`.
- **Body:** `MobileScanner(controller:, onDetect:, placeholderBuilder:, errorBuilder:)`.
  - `placeholderBuilder` is the theme's `CircularProgressIndicator`, centred. It shows on the grey page while the
    permission dialog is up.
  - `errorBuilder` is `ScrollableCenter(child: CustomEmptyView(icon: AppIcons.cameraOff, title:, message:, action:
    CustomElevatedButton(variant: ButtonVariant.tonal, onPressed: () => Navigator.of(context).pop(), child:
    Text(l10n.scanTypeInstead))))`.
- **The camera image:** `BoxFit.cover`, the whole frame scanned, no scan window, no overlay.
- **Colours:** none of its own. The chrome is `AppScaffold`'s, and the image fills the body.

**Detection.** ML Kit reports the same code on frame after frame, and a second `pop` would close 05 or the 03b sheet
underneath. `_detected` therefore returns at once once `_done` is set. Otherwise it takes the first barcode whose
`rawValue?.trim()` is not empty, sets `_done`, and pops it. A blank or null value keeps scanning, and so does a
capture with no barcodes. It also returns once the scanner's route is no longer current
(`ModalRoute.isCurrentOf(context) != true`): back pops the dialog without setting `_done`, the scanner stays mounted
and reading through the dialog's exit animation, and a pop then would close the route beneath it.

**Formats (my call).** Lubricant cans often carry an anti-counterfeit QR code next to their EAN. With every format
enabled, the QR's URL can win and be saved as the barcode. So `_linear` is the 1D formats ML Kit reads on Android, in
this order: `ean13, ean8, upcA, upcE, code128, code39, code93, codabar, itf14`. It is `itf14`, not `itf`: 7.4.2 marks
`BarcodeFormat.itf` `@Deprecated('Use BarcodeFormats.itf14 instead.')`, so naming it would fail `flutter analyze`.
Both are raw value 128, which the Android side maps to ML Kit's `FORMAT_ITF` (`BarcodeFormats.kt`), so every ITF code
is still read.

**Lifecycle (my call).** The torch needs a controller. Passing one turns off `MobileScanner`'s own lifecycle handling,
and the app adds none: CameraX binds to the activity (`bindToLifecycle(activity as LifecycleOwner)`), so the camera stops
when the app leaves the screen and starts again on return. A phone confirms this.

**ML Kit model (my call).** The bundled model is kept, the default: it scans offline from the first use, which the
offline-first app needs. The cost is a larger APK. The unbundled Play-services model downloads on first use and is not
enabled.

### D5 — A nullable, unique `barcode` column, checked before the save

- **The column.** `TextColumn get barcode => text().nullable().unique()();`. SQLite allows many NULLs under `UNIQUE`, so
  products without a barcode never collide. It is declared last, after `stoppedAt`, which is where an `addColumn`
  migration would put it after the first release. **The schema stays at version 1** (sales D11), so a phone that ran an
  older build has a `products` table without the column and must clear its app data once.
- **The model.** `Product` and `ProductDraft` gain `final String? barcode` as an optional last parameter (default null)
  and add it to `props`. No existing call or fixture changes.
- **Refused before the save, not mapped from the constraint.** On a device, `drift_flutter`'s isolate delivers the
  UNIQUE violation as `DriftRemoteException`, which becomes `UnknownFailure` (CLAUDE.md, data-layer spec). Mapping it
  would work only in tests.
  - `NewProductCubit.start()` already reads every product through `getAll()`. From that same fold it keeps `Set<String>
    _barcodes` (default `const {}`) of every non-null barcode, stopped products included, since `UNIQUE` ignores
    `stopped_at`.
  - `_validate` adds `FieldError.barcodeTaken` to `ProductField.barcode` when the trimmed text is in the set. The error
    is shown, like every other 05 field error, after «حفظ المنتج» and cleared by the next edit of the field.
  - The constraint stays as the backstop. If `start()`'s read failed, the set is empty, and a duplicate reaches the
    insert and shows «حصلت مشكلة، حاول تاني».
  - Nothing else writes products while 05 covers the tab bar, so the snapshot holds.
- **Empty is NULL.** A blank or cleared field saves `barcode: null`, never `''`. A second empty string would collide
  under `UNIQUE`.
- **Backup.** `BackupLocalDataSource` loops over `db.allTables` and compares `pragma_table_info` names, so it needs no
  change. Any Drive copy made before this build lacks the column and fails that check with «الملف ده مش نسخة سليمة»
  (flagged).

### D6 — 05's barcode field is text, with the number pad

The value is text, compared and stored exactly as read. EAN and UPC codes are digits, but Code 128 and Code 39, which
the scanner accepts (D4), may carry letters.

The field is `CustomTextInput`, never `CustomNumericInput`, which would group a typed «6221234567890» into
«6,221,234,567,890». It is built like 09's shop phone:
- `textDirection: TextDirection.ltr`;
- `inputFormatters: [DigitsInputFormatter.asciiDigits]`, so a hand-typed «٦٢٢…» equals a scanned «622…»;
- never grouped.

**Keyboard (my call):** `keyboardType: TextInputType.number`, because hand-typed codes are the digits under an EAN. A
code with letters reaches the field from the camera, a USB scanner or a paste; no formatter strips letters.

**No content check (my call):** any non-blank text, trimmed, is a barcode. There is no length, digit or check-digit
rule. The camera only returns codes ML Kit decoded, and a hand-typed slip shows up as 05's duplicate error or as
03b's «مفيش منتج بالباركود ده». Codes compare exactly, so `abc` and `ABC` are two barcodes.

**Placement (my call):** «الباركود» (`isOptional: true`) sits in card 1 right after «اسم المنتج», above the brand
row. Both are optional, full-width identity fields.

**The scan button.** It is the field's `suffix`: `CustomIconButton(icon: AppIcons.scanBarcode, tooltip:
l10n.scanBarcode, style: CustomIconButtonStyle.plain)`, drawn at the end in either direction.
- `_scanBarcode()` awaits `widget.scan(context)`, then returns on null or when the view is unmounted.
- Otherwise it sets the controller's value with the caret at the end, as `_syncMinSealed` does. The controller's
  listener sends the text to `fieldChanged`, which clears a barcode error.
- No Cubit intent is needed, because the View owns the controller.

Undrawn, flagged.

### D7 — 03b: one end control, and a miss as a field error

- **One end control (my call).** The picker's `suffix` is the scan button (as D6's) while nothing is picked, and the
  existing ✕ once something is. This keeps one end control, so the field keeps its width at 320 dp, and ✕ already
  leads back to the empty field. Editing a line starts picked, so scan appears after ✕. A scan therefore never meets
  an existing pick.
- **The products searched.** The products are the sheet's, which `NewSaleCubit.start()` limits to active ones
  (`if (!product.isStopped)`). A stopped product's barcode is unknown here, as the brief wants.
- **`SaleLineCubit.barcodeScanned(String barcode)`.** The lookup lives in the Cubit: the first of `state.products`
  whose `barcode` equals the trimmed code.
  - Found: `productSelected(product)`, which sets its first unit and list price and clears the product error.
  - Not found: it emits `errors[SaleLineField.product] = FieldError.unknownBarcode`, and the picker stays empty.
  - **Why a field error (my call).** It is persistent and spoken with the field. It needs no status, so the same miss
    twice needs nothing to fire again: the message is still there. It clears the way «مطلوب» does, on the next pick,
    scan or submit.
- **The View.** `_scanBarcode()` first unfocuses (`FocusManager.instance.primaryFocus?.unfocus()`), then awaits
  `widget.scan(context)` and calls `barcodeScanned` unless the result is null or the view is unmounted. A third
  `BlocListener` (`previous.product != current.product`), `_writeProduct`, writes the picked product's `sizedTitle`
  into `_product` when it is not null and the text differs, as `_writePrice` writes the price. `_productEdited` then
  sees the title and clears nothing.
- **Why unfocus first (my call).** The scan button sits in the field's tap region, so tapping it leaves a typing
  user's field focused, and the dialog hands focus back when it pops. `RawAutocomplete` re-runs its options on every
  text change while focused (`_canShowOptionsView`), so `_writeProduct`'s title would reopen the list with the picked
  product as its one option. Unfocusing first also drops the keyboard before the camera fills the screen. A tap on
  an option needs nothing: `RawAutocomplete` hides its list itself.
  - It unfocuses the field, not the sheet's scope. `FocusScope.of(context).unfocus()` clears the history of the scope
    above the sheet's, so the sheet's scope still remembers the field and focuses it again when the dialog pops
    (`_routeSetState` → `setFirstFocus`).
  - `optionsBuilder` also lists nothing while the text is exactly the picked product's title, read from the Cubit's
    live state. That covers the field the kit's `onTapOutside` left in the sheet's history: after a tap elsewhere, the
    dialog's pop still focuses the field again, and the keyboard comes back with it, but no list opens over the pick.

### D8 — 03b: a typed barcode lists the product, and Enter picks it (the code changes the brief)

- **Search.** `optionsBuilder` also keeps an option whose `barcode` equals `query.trim()` exactly. A partial code
  matches nothing extra, unlike a folded name, and is not run through `SearchText.fold`, which drops dashes and
  lowercases. Typed Arabic-Indic digits are already ASCII through the field's `asciiDigits`.
- **Why Enter needs a path.** The brief wanted this with "no extra path". A probe of the kit says it is not enough:
  - `AppAutocompleteField` ignores RawAutocomplete's submit.
  - A single-line field unfocuses on Done, and after `receiveAction(TextInputAction.done)` the option list is gone.
  - Most USB and Bluetooth scanners send Enter after the code, so the product would vanish before anyone could tap it.
- **The extra path.** `AppAutocompleteField` gains `final ValueChanged<String>? onSubmitted`, handed to `CustomTextInput`'s
  `onSubmitted`. 03b is its one caller:
  - `onSubmitted: cubit.searchSubmitted`.
  - `searchSubmitted(String text)` picks, as `barcodeScanned` does, the active product whose barcode is exactly the
    trimmed text. Anything else changes nothing.
  - A name typed and submitted still keeps its text, and a typed unknown code shows the empty list, as any unmatched
    search does.
  - The kit's rule holds: only a tap or a caller picks an option. 03's customer field passes no `onSubmitted` and is
    unchanged.

### D9 — The emulator cannot scan

An emulator has no real camera scene, so a demo on one types the barcode: into 05's field, and into 03b's picker
followed by Enter. Every test uses the fake `scan` or the mocked channel (Testing).

## Base (`lib/core/`, `lib/app/`, `pubspec.yaml`)

- **`pubspec.yaml`** — `mobile_scanner: ^7.4.2` (D1). The lock gains that one entry, at 7.4.2.
- **`lib/core/database/tables/products_table.dart`** — `barcode` last (D5). Regenerate `app_database.g.dart` with
  `dart run build_runner build` and commit it.
- **`lib/core/error/field_error.dart`** — `enum FieldError { required, invalidNumber, tooLarge, aboveRemaining,
  barcodeTaken, unknownBarcode }`.
- **`lib/core/presentation/utils/enum_localization.dart`** — `barcodeTaken → l10n.fieldBarcodeTaken` and `unknownBarcode
  → l10n.fieldUnknownBarcode`. The switch is exhaustive, so the compiler demands both.
- **`lib/app/theme/app_icons.dart`** — four Lucide glyphs from `lucide_icons_flutter` 3.1.20's `codepoints.json`:

  | Icon | Codepoint | Lucide name |
  |---|---|---|
  | `scanBarcode` | `0xe535` | `scan-barcode` |
  | `torch` | `0xe0d3` | `flashlight` |
  | `torchOff` | `0xe0d4` | `flashlight-off` |
  | `cameraOff` | `0xe065` | `camera-off` |

  `assets/fonts/Lucide.ttf` is byte-identical to that package's font (`cmp`), so the glyphs are present.
- **`lib/core/widgets/app_autocomplete_field.dart`** — `onSubmitted` (D8).
- **`lib/core/presentation/utils/barcode_scanning.dart`** (new) — `BarcodeScan`, `scanBarcode`, `_BarcodeScanner`,
  `_linear` (D3, D4).
- **`android/app/src/main/AndroidManifest.xml`** — `<uses-permission android:name="android.permission.CAMERA" />`
  before `<application>` (D2).

### Kit changes

There is one: `AppAutocompleteField.onSubmitted`. It gets its `widgets.md` line and a test. It draws nothing, so it gets
no gallery entry. The scanner reuses `AppScaffold`, `CustomIconButton`, `CustomEmptyView`, `ScrollableCenter` and
`CustomElevatedButton`.

## Products (`lib/features/products/`)

- **`model/product.dart`, `model/product_draft.dart`** — `barcode` (D5).
- **`data/products_local_data_source.dart`** — `add()` writes `barcode: Value(draft.barcode)`, and `_toProduct` reads
  `barcode: row.barcode`. `ProductsRepository` is unchanged.
- **`view_model/new_product_state.dart`** — `ProductField.barcode`, after `name`. `shows()` leaves it visible in every
  sale mode.
- **`view_model/new_product_cubit.dart`** — `_barcodes` from `start()`. `_validate` reads `state.text(ProductField.barcode)`,
  adds `barcodeTaken` for a taken one, and builds the draft with `barcode: barcode.isEmpty ? null : barcode`.
- **`view/new_product_view.dart`** — `scan` (D3). The controller map already covers every `ProductField`, so the new one
  needs no setup. The field and `_scanBarcode()` follow D6.
- **Reactivating the match** (`reactivateMatch()`) still saves nothing typed, so a barcode scanned before «تفعيل
  المنتج» is dropped: no screen edits the reactivated product (flagged).

## Sales (`lib/features/sales/`)

- **`view_model/sale_line_cubit.dart`** — `barcodeScanned(String)` (D7) and `searchSubmitted(String)` (D8), sharing one
  private lookup. `SaleLineState` is unchanged.
- **`view/widgets/sale_line_sheet.dart`** — `scan` through `showSaleLineSheet` to `_SaleLineSheet` (D3). In `_picker`:
  the suffix (D7), the barcode clause in `optionsBuilder` and `onSubmitted` (D8). `_writeProduct` joins the
  `MultiBlocListener`.
- **`new_sale_view.dart`** — unchanged. Its one `showSaleLineSheet` call (`_openLine`) keeps the default.

Sales still imports products one way. Both features import `core`'s `scanBarcode`, and products never imports sales.

## Strings

New keys: the Arabic template with descriptions, then English. There are no counts, so no plurals.

| Key | Arabic | English | Where |
|---|---|---|---|
| `barcode` | الباركود | Barcode | 05's optional field |
| `scanBarcode` | امسح الباركود | Scan barcode | The scan buttons' tooltip (05, 03b) and the scanner's title |
| `scanHint` | وجّه الكاميرا على الباركود | Point the camera at the barcode | The scanner's subtitle |
| `torchOn` | شغّل الفلاش | Turn on the flash | The torch button while off |
| `torchOff` | اقفل الفلاش | Turn off the flash | The torch button while on |
| `cameraDenied` | مفيش إذن للكاميرا | No camera access | The scanner's title when the camera is refused |
| `cameraDeniedBody` | اسمح للبرنامج يستخدم الكاميرا من إعدادات الموبايل، أو اكتب الباركود بإيدك | Allow the app to use the camera in the phone's settings, or type the barcode | Under it |
| `cameraUnavailable` | الكاميرا مش شغالة | The camera isn't working | The scanner when there is no camera or it fails |
| `scanTypeInstead` | اكتبه بإيدك | Type it instead | The button that closes the scanner from either state |
| `fieldBarcodeTaken` | الباركود ده على منتج تاني | This barcode is on another product | 05's field error |
| `fieldUnknownBarcode` | مفيش منتج بالباركود ده | No product has this barcode | 03b's picker error |

**Reused:**
- `clear`, for the ✕.
- `optional`, the field's chip.
- `saleLineAvailable`, for the helper after a scan.
- `genericError`, through `Failure.localized`, for D5's backstop.
- The back tooltip, from `MaterialLocalizations`.

«البرنامج» follows `backupIncompatible`'s word for the app.

## Rules and docs

| File | Change |
|---|---|
| `CLAUDE.md` | Built: products carry an optional, unique barcode; 05 records it by camera or typing; 03b picks by scan, a typed barcode or Enter; `core/presentation/utils/barcode_scanning.dart` (`scanBarcode`) joins the list beside `url_launching.dart` ("These three" → four); `mobile_scanner` ^7.4.2, locked at 7.4.2; the manifest declares `CAMERA`, as the plugin's does; tests mock its channel `dev.steenbakker.mobile_scanner/scanner/method` and pass a fake `scan` to `NewProductView` and `showSaleLineSheet`. Not built: scanning anywhere else; a barcode on an existing product. The issue list gains #28 |
| `architecture.md` | DI: a platform surface a view opens is a constructor argument defaulting to the real function (`NewProductView.scan`, `showSaleLineSheet(scan:)`), as `BackupLocalDataSource` takes `directory`; tests pass a fake |
| `routing-and-navigation.md` | The barcode scanner is a full-screen dialog `scanBarcode` opens on the root navigator, not a GoRoute. It returns a value to the field that opened it, from a page (05) or a sheet (03b), as a sheet launcher does |
| `localization.md` | A barcode is text: ASCII digits through `DigitsInputFormatter.asciiDigits`, laid out left-to-right, never grouped, compared exactly and never folded with `SearchText` |
| `widgets.md` | `AppAutocompleteField`: "Done keeps the typed text and hands it to `onSubmitted`; only a tap or the caller picks an option", and `onSubmitted` in its parameter list |

## Testing

Test paths mirror `lib/`. `test/support/products.dart`'s `sampleProduct` and `sampleDraft` gain `String? barcode`
(default null), so existing calls are untouched.

The scanner test mocks the plugin's method channel and gives its two event channels (`…/scanner/event`,
`…/scanner/deviceOrientation`) a silent `MockStreamHandler`. The method handler answers every call: `state` and
`request` from the test, `start` by throwing `MOBILE_SCANNER_NO_CAMERA_ERROR`, and anything else (`stop`, the
debug-mode restart; `updateScanWindow` and `stop` again from the controller's dispose) with null. The handlers are
installed in `setUp` and never removed, because the dispose calls run unawaited after the test body. Every test
therefore ends with the controller in an error state: a test left with the camera starting would spin forever and
hang `pumpAndSettle`. The scanner opens from a sheet inside a `GoRouter` app, as the real app is, so Android's back
goes through go_router (my call). Every feature test passes a fake `scan`.

| Test | Asserts |
|---|---|
| `test/core/presentation/utils/barcode_scanning_test.dart` (new) | Opened from inside a `showAppBottomSheet` in a `GoRouter` app. `state` → 2 and `request` → false: «مفيش إذن للكاميرا» and its body, and `start` never called; «اكتبه بإيدك» returns null and the sheet is still there; no torch button. The back tooltip, and Android's back (`handlePopRoute`), each return null and leave the sheet, and a code read one frame after either still leaves the sheet. Two `onDetect` calls (`tester.widget<MobileScanner>(…).onDetect!`) return the first value trimmed, once, and the sheet stays. Blank, null and empty captures keep it open. `state` → 1 and `start` throwing: «الكاميرا مش شغالة», no body. The torch shows «شغّل الفلاش» for `off` and «اقفل الفلاش» for `on`, set on the controller's value. The controller's `formats` are exactly `_linear`. ar and en; `expectMeetsGuidelines` |
| `test/core/widgets/app_autocomplete_field_test.dart` (extended) | Done hands the typed text to `onSubmitted`, picks nothing, keeps the text and closes the list. Without `onSubmitted`, the existing "Done keeps what was typed" test still holds |
| `test/core/presentation/utils/enum_localization_test.dart` (extended) | The two `FieldError`s in ar and en |
| `test/app/theme/app_icons_test.dart` (extended) | The four codepoints |
| `test/core/database/app_database_test.dart` (extended) | Two products without a barcode both insert; a second product with an existing barcode is rejected |
| `test/features/backup/data/backup_local_data_source_test.dart` (seed extended) | `_seed`'s product carries a barcode, so the existing restore test proves a copy's barcodes come back, and that restoring over a phone holding the same barcode raises no UNIQUE conflict (every table is emptied before any insert) |
| `test/features/products/data/products_local_data_source_test.dart` (extended) | A draft's barcode reads back from `getAll` and `watchAll`; without one it reads back null |
| `test/features/products/view_model/new_product_cubit_test.dart` (extended) | A padded barcode saves trimmed; blank saves null; an active or a stopped product's barcode → `barcodeTaken` on submit, nothing saved, the other fields still validated; a stopped product's barcode, or a padded active one, alone keeps an otherwise valid form unsaved; editing the field clears it; with `getAll` a `Left`, the draft goes to the repository |
| `test/features/products/view/new_product_view_test.dart` (updated) | `pump` builds `NewProductView(scan: …)`. «الباركود» is between «اسم المنتج» and «الماركة», LTR, the number pad, «اختياري»; the «امسح الباركود» button fills it from the fake, caret at the end, and the save carries it; a null result keeps typed text; typed «٦٢٢١٢٣٤٥٦٧٨٩٠» reads «6221234567890»; «الباركود ده على منتج تاني» shows after a save and nothing is saved; the existing 320-wide, 1.3× test still holds; ar and en; `expectMeetsGuidelines` |
| `test/features/sales/view_model/sale_line_cubit_test.dart` (extended) | `barcodeScanned` picks the product with its first unit and list price and clears a product error; an unknown code → `unknownBarcode`, product null, and it stays on a second miss; a pick from the list after a miss clears it; `searchSubmitted` picks on an exact, padded code and changes nothing for a name or a prefix |
| `test/features/sales/view/widgets/sale_line_sheet_test.dart` (extended) | `open` passes `scan:`. Scan shows while empty and ✕ once picked, and editing starts with ✕. The fake's code picks the product, writes `sizedTitle`, shows «متاح: …» and adds the line. With a fake that pushes and pops a real dialog, a scan after typing a query, known or unknown, leaves no option list open, the field unfocused and the keyboard down; after typing and a tap elsewhere in the sheet, a known code still opens no list over the pick. An unknown code shows «مفيش منتج بالباركود ده» and the field stays empty, still shown after a second scan. Typing the exact code lists the product and a prefix lists none; Done on the exact code picks it, and Done on a name keeps the text and picks nothing. «AB-12» lists and picks only as written: «ab12», «ab-12» and «AB12» list and pick nothing. A code typed in Arabic-Indic digits lists and picks its product. ar and en; `expectMeetsGuidelines` |

Before the PR: `flutter analyze`, `flutter test`, a whole-branch review in `docs/review/`, and the issue's phone run, after
clearing the app's data:
- scan a real can on 05 and save it, then try the same can on a second product;
- scan it on 03b and save the sale; then type a query on 03b, tap scan, scan the can, and check that no options list
  opens over the pick and the keyboard stays down (the tests prove D7 with a plain dialog standing in for the camera);
  then type a query, tap elsewhere in the sheet, and scan: the keyboard comes back, and an unknown code lists the query
  again under the error (the kit's `onTapOutside`, deferred in the review);
- deny the camera, then choose "don't ask again", and type the barcode on both screens;
- check that a can's QR code is ignored and the torch works;
- background the app with the scanner open, then come back.

## Review focus

The five inputs most likely to bite a user:

1. **A duplicate on 05:** an active or stopped product's barcode is refused with nothing saved. Two products without a
   barcode both save, since an empty field is NULL, not ''. A padded barcode saves trimmed.
2. **A scan on 03b:** an active product's barcode picks it with its first unit, list price and the stock left after the
   earlier lines. A stopped or unknown one shows the error and leaves the field empty.
3. **The camera refused**, first time and after "don't ask again": the message, «اكتبه بإيدك» and back all return to
   the field with its text kept, and typing still works.
4. **A can with a QR code beside its EAN:** only the EAN is read. A code seen on many frames pops once and never closes
   05 or the 03b sheet beneath.
5. **A USB or Bluetooth scanner:** on 03b the code plus Enter picks the product, and without Enter the list shows it.
   On 05 the code lands in the field. Hand-typed Arabic-Indic digits match a scanned code.

## Risks

- **Clearing app data once (D5):** an older install's `products` has no `barcode`, so every products read fails until
  the data is cleared.
- **Drive copies made before this build** fail restore's column check («الملف ده مش نسخة سليمة»), and #26's `used_oil`
  column does the same. Pre-release, the copies are the developer's.
- **A failed read on 05** leaves `_barcodes` empty, so a duplicate shows «حصلت مشكلة، حاول تاني» from the constraint.
- **A stopped product keeps its barcode for good**, since no screen edits one. A new product with that barcode is
  refused, and reactivating the old one is the way.
- **The APK grows** by the bundled ML Kit barcode model (D4).
- **Merging with #26:** both append a column after `stopped_at`, and both add a field to `Product`, `ProductDraft`,
  `ProductField` and 05's card 1.
  - Resolve the table by hand and regenerate `app_database.g.dart`; never hand-merge it.
  - The merged column order is what every later Drive copy must match.
- **Flagged to the design owner:**
  - 05's undrawn field, its place under «اسم المنتج» and its number pad (D6).
  - 03b's scan as the picker's end control, swapped with ✕ (D7), and the unknown-barcode message as a field error.
  - The scanner surface (D4): app bar title, subtitle and torch, a spinner while starting, and the denied and
    unavailable states with «اكتبه بإيدك».
  - The duplicate error.
  - Enter picking an exact barcode (D8).
  - «امسح الباركود» (scan) shares its verb with `clear` («مسح», the ✕ tooltip) and «اتمسح المصروف». On 03b the two
    alternate in the picker's end slot, so a screen reader says «امسح الباركود» and then «مسح» for opposite actions,
    and on 05 the button sits where a clear button usually goes. «امسح الكود» is how a shop says scan, so the copy is
    kept; «صوّر الباركود» is the alternative if the owner wants one.
- **Flagged to the user** (each settled with the recommended option, as pre-approved):
  - Flagged for the user: should Enter in 03b's picker pick the product whose barcode was typed exactly, at the cost of
    `AppAutocompleteField.onSubmitted`, a kit change the issue never asked for, against the brief's "no extra path"?
    Chose to build it (D8), because the kit's list closes on Done, so a USB or Bluetooth scanner that sends Enter would
    lose the product before anyone could tap it.
  - Flagged for the user: should a Drive copy made before this build still restore, with its products given no
    barcode? Chose no: restore's column check refuses it with «الملف ده مش نسخة سليمة», because the schema stays at
    version 1 until the first release, this same build already makes the phone clear its data once, and #26's
    `used_oil` column does the same. Accepting it would mean a column-aware restore.
  - Noted, no answer needed: the issue's exact pin is withdrawn for a caret like every other line, since its premise
    that the repo pins exactly was wrong (D1); the scanner is a dialog,
    which the brief allows ("route or modal", D4); the seam is a constructor argument, which the brief left to the
    builder (D3); the #26 merge; a barcode scanned before «تفعيل المنتج» is dropped, since adding a barcode to an
    existing product is Out.

## Packages

Probed 2026-10-17 in this worktree. `flutter pub add mobile_scanner:7.4.2` was run for the probes and reverted with
`git checkout -- pubspec.yaml pubspec.lock`. Flutter 3.44.6 / Dart 3.12.2.

**Verified by resolution, source or probe**

- **Resolution.** `flutter pub add mobile_scanner --dry-run` → `+ mobile_scanner 7.4.2`, "Would change 1 dependency".
  Its dependencies (`collection`, `meta`, `plugin_platform_interface`, `web`) are already locked, so no locked version
  moves. 7.4.2 is pub.dev's latest (2026-09-14), `sdk: ^3.7.0`, `flutter: ">=3.29.0"`.
- **Android.**
  - `minSdk = 23`, at or below `flutter.minSdkVersion` 24 (`FlutterExtension.kt`); `compileSdk = 36`; Java and JVM 17.
  - It applies `kotlin-android` itself when `android.builtInKotlin=false`, which the app's `gradle.properties` sets.
  - Dependencies: `androidx.camera:camera-camera2` and `camera-lifecycle` 1.6.1, and the bundled
    `com.google.mlkit:barcode-scanning:17.3.0`. The unbundled Play-services model needs
    `dev.steenbakker.mobile_scanner.useUnbundled=true`, which is not set.
  - Its manifest declares `CAMERA` and `android.hardware.camera` `required="false"`.
  - Deprecated in 7.4.2: `BarcodeFormat.itf` (use `itf14`), `BarcodeFormat.codebar`, `Barcode.rawBytes` and
    `calculateBoxFitRatio`. Only `itf` was in the design, and D4 now names `itf14`.
  - `MobileScanner.useAppLifecycleState` applies only without a controller, as D4's lifecycle note assumes.
  - The controller's `dispose()` calls the channel's `updateScanWindow` and `stop`; `toggleTorch()` returns at once
    unless the camera is running.
- **Permission.** `_requestCameraPermission` reads `state` and, unless it is 1 (authorized), calls `request`. `false`
  throws `MobileScannerException(permissionDenied)`, which `MobileScanner` hands to `errorBuilder`.
  `MOBILE_SCANNER_NO_CAMERA_ERROR` maps to `unsupported`.
- **Probe: the scanner under `flutter test`**, with the channel mocks above.
  - Denied calls `stop, state, request` and reaches `errorBuilder` with `permissionDenied`; `torchState` stays
    `unavailable`.
  - A `Dialog.fullscreen` opened by `showDialog` from inside `showAppBottomSheet` popped once with
    `'6221234567890'` after two `onDetect` calls (`' 6221234567890 '`, then `'999'`), and the sheet stayed.
  - `state` 1 with a throwing `start` calls `stop, state, start` and reaches `errorBuilder` with `unsupported`.
  - Disposing the controller raised nothing.
- **Probe: `AppAutocompleteField` today.** After `enterText` of an exact code the option shows. After
  `receiveAction(TextInputAction.done)` the field is unfocused, the option is gone and nothing was picked (D8).
- **Fonts.** `assets/fonts/Lucide.ttf` equals `lucide_icons_flutter` 3.1.20's `lucide.ttf`.
- **Drift.** 2.35.1's `ColumnBuilder.unique()` exists (`columns.dart:315`).

**Only on a phone**

- The permission dialog, and "don't ask again".
- EAN-13 on real cans under shop light, and the torch.
- A can's QR code being ignored.
- The camera stopping in the background and restarting on resume with a controller (D4).
- A USB or Bluetooth scanner: its Enter reaching `onSubmitted` through Android's hardware-keyboard path, and letters
  under an Arabic hardware layout.
- The merged manifest's `CAMERA`, from a debug build.
- The APK's size.

## Builder check

A fresh reader checked this design against the code on 2026-10-17. These are the questions a builder would have to
guess at, with where the answer comes from.

**Answered by the issue, the brief or the code**

- *Is a duplicate refused as soon as it is typed or scanned, or on save?* On save, as a field error under «الباركود»,
  as the brief decided and as 05's other errors behave (D5).
- *Does a stopped product's barcode block a new one?* Yes. The brief decided on one unique column, and `UNIQUE`
  ignores `stopped_at` (D5).
- *Should a scan on 05 that hits a stopped product offer to reactivate it or move the barcode?* No. Adding a barcode
  to an existing product is Out in the issue.
- *Does a scan or Enter on 03b add the line to the invoice?* No. It picks the product, as the brief says, and
  «إضافة للفاتورة» still adds it (D7, D8).
- *Which products can 03b find by barcode?* The sheet's own products. `NewSaleCubit.start()` keeps only active ones
  (`if (!product.isStopped)`) (D7).
- *A route or a modal?* The brief allows either ("one full-screen route or modal"), and the design picks the dialog
  (D4).
- *Exact pin or caret?* A caret, `^7.4.2`, like every other line: the issue's "pinned to an exact version, as the repo
  pins" rests on a premise the code contradicts, and the lock holds 7.4.2 (D1, amended).
- *Where does the camera permission go?* In the app's manifest, as the brief decided, beside the plugin's own (D2).
- *Do the export, the invoice or 04's tiles show the barcode?* No (Out).
- *Does restore need a change?* No. `BackupLocalDataSource` compares `pragma_table_info` names in `cid` order and
  restores with `INSERT … SELECT *`, so the new column is checked and copied with no code change (D5).
- *What is the seam's precedent?* `BackupLocalDataSource({required db, this.directory = getTemporaryDirectory})` and
  `BackupRemoteDataSource({…, this.httpClient = http.Client.new})`, both verified in `lib/features/backup/data/` (D3).
- *How do tests avoid the camera?* Feature tests pass a fake `scan`. The scanner test mocks the plugin's method and
  event channels (Testing).

**Settled by the builder (my call)**

- `itf14`, not the deprecated `itf` (D4).
- 03b unfocuses the field before scanning and lists nothing while the text is the pick's title, so the options list
  does not reopen over the pick (D7).
- No length or check-digit rule on a barcode, and exact, case-sensitive matching after a trim (D6).
- Null and empty captures keep scanning, like blank ones (D4).
- The scanner test's channel handling, and its router app (Testing).
- 05's layout test stays at 320 wide and 1.3× text, as today. The 2× case is dropped: it would test 05's existing
  three-across row, not this feature.

**Only the user could answer** (settled with the recommended option; see Risks → Flagged to the user)

- Enter picking an exact barcode through `AppAutocompleteField.onSubmitted` (D8).
- Drive copies made before this build failing restore.
