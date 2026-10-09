# Settings — Design

**Date:** 2026-10-09
**Status:** Approved 2026-10-09 (every open question settled with its recommended answer, as the user authorized)
**Issue:** #20 · branch `20-settings-shop-data-currency-and-the-default-threshold-09` · PR → `main`
**Source design:** row 7 PDF frame 09 (its first two cards), frame 08's header line «01000000000 · شارع التحرير، الجيزة»,
10's `settings` card, row 6's screen map (Figma `2067:752`: «بيانات المحل · اللغة · العملة · حد النقص الافتراضي ·
النسخ الاحتياطي · تصدير Excel», the last two out of scope) and 11's «اتظبط» («اسم المحل موحّد «محل الجنزوري للزيوت»»)
**Builds on:** `2026-10-08-sales-and-expenses-design.md` (D7, D11), `2026-10-08-invoice-design.md` (D5, which this
supersedes), `2026-10-09-home-design.md` (D3, D6, whose shop name this supersedes), the kit spec's "Settings live in the
database" and `docs/review/2026-10-03-row-7-widget-audit.md`

## Intent

Let the shop set the name, phone and address its invoices print, and the shortage threshold new products start with.
One database row holds them; settings owns it, and home, the invoice and new product read it.

**Success:**

- 09 shows «بيانات المحل» with the stored name and phone, the language toggle, «جنيه مصري · ج.م» and the threshold.
- Saving the shop sheet updates 09, home's hero and the next invoice at once, through one stream.
- Each step of «حد النقص الافتراضي» saves; the next new product (05) opens with it in «حد النقص».
- An invoice prints the stored name and, under it, «{phone} · {address}» with whichever parts exist.
- `flutter analyze` and `flutter test` are clean, CI is green, a local `flutter build apk --debug` succeeds, and 09 works
  on an Android phone in both languages.

## Scope

**In:** the `settings` table; the settings model, data source, repository, `SettingsCubit`, `ShopCubit` and DI; 09's
first two cards and the shop sheet; `OilApp`'s provider; 05's seeded threshold; the invoice header; home's hero name;
strings in both languages; rule and doc updates; tests.

**Out:** the «النسخ الاحتياطي · Google Drive» card, backup, `BackupCubit` and home's `BackupStatusChip`; the «تصدير
Excel» card and 12; choosing a currency; editing an existing product's threshold (no frame); a migration; moving the
language into the database; a logo.

## Decisions

### D1 — One settings row in the database

A Drift table `settings` holds exactly one row (`CHECK (id = 1)`), inserted by `onCreate` with the name the app ships
with, «محل الجنزوري للزيوت», and a threshold of 3. 10 draws `settings` as key/value rows (`key TEXT PK`, `value TEXT`:
store · language · currency · default_min); this spec stores one typed row instead (name, phone, address, default
threshold), so the database checks each column. The kit spec put settings in the database so a backup restores them.
The language stays in `LocaleCubit`'s hydrated storage and out of the database (audit), and the currency is not stored
(D4). **The schema stays at version 1** (sales D11): a phone that ran an earlier build has a version-1 database
without `settings`, so its app data is cleared once. The PR says so.

### D2 — Settings is a leaf; its Cubit is app-scoped

`lib/features/settings/` imports no other feature, and the imports run one way: products → settings (the model and
the repository, in `NewProductCubit`); sales → settings (the model in `invoice_pdf.dart`, the app-scoped
`SettingsCubit` and `SettingsState` in `InvoiceView`); home → settings (the app-scoped `SettingsCubit` and
`SettingsState` only). `SettingsCubit` is app-scoped, as `LocaleCubit` is: `registerLazySingleton`, started by its
registration, provided once in `OilApp` with `BlocProvider.value`. Any view may read an app-scoped Cubit from context
(home's hero, the invoice, 09); that is the one exception to "never another feature's ViewModels". `SettingsCubit`
cannot live in `core/presentation/manager/` beside `LocaleCubit`: `core/presentation/` imports no feature; only
`core/di/` composes them.

### D3 — The shop editor is a sheet

No frame draws it. Tapping «بيانات المحل» opens `showAppBottomSheet` with three fields and «حفظ»; its own form Cubit
comes from `sl` at the launcher (sales D7). Saved → it pops `true` and 09 shows «اتحفظت بيانات المحل». Flagged to the
design owner.

### D4 — The currency is read-only

The app is EGP only: `Money` is piasters and `currencySymbol` is «ج.م». The row reads «العملة» over «جنيه مصري ·
ج.م», with no chevron and no tap; 09 draws a chevron. Nothing is stored. Flagged to the design owner.

### D5 — The default threshold

- Each step saves at once through `SettingsCubit`; there is no save button. The stepper draws the stored value, so the
  stream is the one source.
- Bounds 0 to 99, owned by `SettingsCubit` (`maxDefaultMinSealed`); the stepper draws them and the database checks
  ≥ 0. 0 is allowed: home D3 reads a threshold of 0 as "no alert", and 05 already accepts it.
- It seeds new products only. Existing products keep their own `min_sealed`; no frame edits one.
- `NewProductCubit.start()` reads it once through `SettingsRepository.get()` and seeds «حد النقص» only while the user
  has not touched the field. The literal '3' in `NewProductState` goes.

### D6 — Where the shop's name shows

Home's hero, the invoice header and 09's row show the stored name, as typed, in both languages: it is the shop's data,
not copy, so an English UI shows «محل الجنزوري للزيوت». `appTitle` stays for the task switcher (`onGenerateTitle`),
`RouteErrorView`, and as the fallback while `SettingsCubit` is not loaded (home, the invoice). 08's note «ولا تليفون
على الفاتورة» means the customer's phone; the shop's phone is the line under the name.

### D7 — Frame choices settled here

- **The backup and Excel cards are not drawn** until their phases, as home left out its backup pill.
- **«على الفاتورة»** is the shop row's `trailing`, before the chevron, centred as 09 draws it; `AppTone.info`
  (widgets.md: "on the invoice"). The subtitle isolates the name and the phone.
- **The threshold row** is a label column and the stepper in a `Wrap(spaceBetween)`, as the language row is: the
  audit refuted an `AppListTile` trailing-control variant, and 2× text must not break the title mid-word.
- **Titles** in `TS.semi14` (`AppListTile`'s and the language label's); 09 draws «اللغة» and «حد النقص الافتراضي»
  bolder. **Card gap** `AppSpacing.s12` (kit D7); 09 draws 10.
- **Undrawn states:** a spinner, `CustomErrorView` with retry; a failed step and a failed save show the localized
  failure in `CustomSnackBar.showError`.

## Base (`lib/core/`, `lib/app/`)

- **`lib/core/database/tables/settings_table.dart`** (new):

  ```dart
  @DataClassName('SettingsRow')
  class Settings extends Table {
    IntColumn get id => integer()();
    TextColumn get shopName => text()();
    TextColumn get shopPhone => text().nullable()();
    TextColumn get shopAddress => text().nullable()();
    IntColumn get defaultMinSealed => integer().withDefault(const Constant(3))();

    @override
    Set<Column> get primaryKey => {id};

    @override
    List<String> get customConstraints => [
      'CHECK (id = 1)',
      'CHECK (default_min_sealed >= 0)',
    ];
  }
  ```

- **`app_database.dart`** — `Settings` joins `@DriftDatabase(tables:)` (eight tables); `schemaVersion` stays 1:

  ```dart
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await into(settings).insert(
        SettingsCompanion.insert(id: const Value(1), shopName: 'محل الجنزوري للزيوت'),
      );
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
  ```

  `id` is the rowid alias (drift_dev 2.35.1 treats a single integer primary key so), so the companion takes it as an
  optional `Value`. Regenerate `app_database.g.dart` with `dart run build_runner build` (`build.yaml` limits it to
  `lib/core/database/**`) and commit it.
- **`core/di/dependency_injection.dart`** — `initSettings()` before `initProducts()`.
- **`lib/app/app.dart`** — `OilApp` wraps `_OilAppView` in a `MultiBlocProvider` of `BlocProvider.value(value:
  sl<LocaleCubit>())` and `BlocProvider.value(value: sl<SettingsCubit>())`.

### Kit changes

None. `QuantityStepper(framed: false)` already draws 09's unframed soft −/+ around the value, left to right.

## Settings data (`lib/features/settings/`)

- **`model/shop_settings.dart`** — `class ShopSettings extends Equatable` with `shopName` (`String`), `shopPhone`
  (`String?`), `shopAddress` (`String?`), `defaultMinSealed` (`int`), all in `props`.
- **`data/settings_local_data_source.dart`** — `SettingsLocalDataSource({required this.db})`; throws, never catches.
  The CHECK leaves one row, so no `where`:
  - `Stream<ShopSettings> watch()` — `db.select(db.settings).watchSingle().map(_toSettings)`;
  - `Future<ShopSettings> get()` — the same select's `getSingle()`;
  - `Future<void> updateShop({required String name, String? phone, String? address})` —
    `db.update(db.settings).write(SettingsCompanion(shopName: Value(name), shopPhone: Value(phone), shopAddress:
    Value(address)))`;
  - `Future<void> updateDefaultMinSealed(int value)` — writes `SettingsCompanion(defaultMinSealed: Value(value))`.
- **`data/settings_repository.dart`** — `SettingsRepository({required this.local})`: `watch()` through `guardStream`;
  `get()`, `updateShop({required String name, String? phone, String? address})` and `updateDefaultMinSealed(int)`
  through `guard`, the two writes `→ Either<Failure, Unit>` (`.then((_) => unit)`, as `ProductsRepository.stop`).
- **`view_model/settings_state.dart`** — `enum SettingsWrite { idle, inProgress, failed }`; sealed `SettingsState` with
  `ShopSettings? get settings => null`; `SettingsLoading()`; `SettingsLoaded({required this.settings, this.write =
  SettingsWrite.idle, this.writeFailure})`, whose `@override final ShopSettings settings` narrows the getter;
  `SettingsError(failure)`.
- **`view_model/settings_cubit.dart`** — `SettingsCubit({required this.repository})`, first state `SettingsLoading`,
  `static const maxDefaultMinSealed = 99`:
  - `watch()` swaps its subscription as `ProductsCubit.watch()` does: `Left` → `SettingsError`; `Right` → stores the
    settings and emits `SettingsLoaded` with the held `_write` and `_writeFailure`.
  - `setDefaultMinSealed(int value)` returns unless loaded, different and within `0..maxDefaultMinSealed`; emits
    `inProgress`, awaits `updateDefaultMinSealed`, then `idle` or `failed` with the failure (`if (isClosed) return;`
    first). The stream redraws the value; nothing is optimistic.
  - `close()` cancels the subscription.
- **`view_model/shop_state.dart`** — `enum ShopStatus { editing, inProgress, saved, failed }`; one `final class
  ShopState` with `name`, `phone`, `address` (`String`, default ''), `error` (`FieldError?`, the name's), `status`,
  `failure`, `copyWith` and `isBusy` (`inProgress` or `saved`).
- **`view_model/shop_cubit.dart`** — `ShopCubit({required this.repository})`: `start(ShopSettings)` emits the stored
  values (null → ''); `nameChanged` (clears `error`), `phoneChanged`, `addressChanged` ignore an unchanged text;
  `submit()` returns while busy, trims all three, emits `error: FieldError.required` with `editing` for an empty name,
  else `inProgress`, `updateShop(name:, phone:, address:)` with an empty phone or address as null, `if (isClosed)
  return;` (the sheet can be swiped away mid-save), then `saved` or `failed` keeping the input.
- **`settings_di.dart`** — `initSettings()`: the data source and repository as lazy singletons;
  `sl.registerLazySingleton(() => SettingsCubit(repository: sl())..watch(), dispose: (cubit) => cubit.close())`;
  `ShopCubit` as a factory. get_it 9.2.1 (the locked version) disposes last-registered first, so `sl.reset()` closes
  the Cubit before the database.

## Settings tab (09)

`view/settings_view.dart`, rewritten; the branch stays `const SettingsView()`. `AppScaffold(title: navSettings)`:

- A `BlocListener<SettingsCubit, SettingsState>`, `listenWhen` both loaded and `write` changed; on `failed`,
  `CustomSnackBar.showError(context, message: writeFailure?.localized(l10n) ?? l10n.genericError)`.
- A `BlocBuilder` with `buildWhen: (previous, current) => current is! SettingsLoaded || previous.settings !=
  current.settings`: Loading → `Center(child: CircularProgressIndicator())`; Error → `ScrollableCenter(child:
  CustomErrorView(message: failure.localized(l10n), onRetry: cubit.watch))`; Loaded → `_SettingsBody(settings)`.

`_SettingsBody` (private) is a `ListView` padded `AppSpacing.s16`, cards `s12` apart:

1. **Shop card** — `DividedList(children: [AppListTile(title: settingsShop, subtitle: phone == null ? shopName :
   settingsShopSubtitle(AppFormat.isolate(shopName), AppFormat.isolate(phone)), trailing: CustomBadge(text:
   settingsOnInvoice, tone: AppTone.info), onTap: () => _editShop(context, settings))])`, with the chevron.
   `_editShop` awaits `showShopSheet(context, settings: settings)`; `true` and still mounted →
   `CustomSnackBar.showSuccess(context, message: l10n.shopSaved)`.
2. **Preferences card** — one `DividedList`, three children:
   - the language row as built (`Wrap` of `settingsLanguage` and the compact `CustomSegmentedControl` on
     `LocaleCubit`), padded `symmetric(vertical: AppSpacing.s10)`;
   - `AppListTile(title: settingsCurrency, subtitle: settingsCurrencyValue)`, no `onTap` (D4);
   - the threshold row, padded the same: the language row's `Wrap` (`spaceBetween`, `center`, `spacing: s12`,
     `runSpacing: s8`) of a start-aligned `Column(mainAxisSize: min, spacing: AppSpacing.s2)` — `settingsMinSealed`
     in `TS.semi14` `onSurface` over `settingsMinSealedHint` in `TS.regular12` `onSurfaceVariant` — and
     `QuantityStepper(semanticLabel: settingsMinSealed, value: settings.defaultMinSealed, max:
     SettingsCubit.maxDefaultMinSealed, onChanged: context.read<SettingsCubit>().setDefaultMinSealed)` (`min` defaults
     to 0).
3. **Debug only** — the gallery `DividedList` under `kDebugMode`, unchanged.

## Shop sheet

`view/widgets/shop_sheet.dart`: `Future<bool?> showShopSheet(BuildContext context, {required ShopSettings settings})`
returns `showAppBottomSheet<bool>` around `BlocProvider(create: (_) => sl<ShopCubit>()..start(settings), child: const
_ShopSheet())`. The State owns three controllers, filled from `cubit.state` in `initState` and feeding the Cubit, as
`_ExpenseSheet` does.

- `AppBottomSheet(title: settingsShop, footer: FormFooter(decorated: false, onPrimary: cubit.submit, primaryLabel:
  save, isLoading: state.isBusy))`, child a `Column(crossAxisAlignment: stretch, spacing: AppSpacing.s12)`:
  - `CustomTextInput(label: shopName, isRequired: true, errorText: state.error?.localized(l10n))`;
  - `CustomTextInput(label: shopPhone, isOptional: true, keyboardType: TextInputType.phone, textDirection:
    TextDirection.ltr, inputFormatters: [DigitsInputFormatter.asciiDigits])`, never grouped, as 03's phone;
  - `CustomTextInput(label: shopAddress, isOptional: true)`.
- A `BlocListener` on `status`: `saved` → `Navigator.of(context).pop(true)`; `failed` → the localized failure in
  `CustomSnackBar.showError`, the sheet stays.

## New product (05) change

- `NewProductState`'s `input` default becomes `const {}`.
- `NewProductCubit({required this.repository, required this.settingsRepository})`; `initProducts()` registers it with
  `settingsRepository: sl()`. `start()` reads both at once:

  ```dart
  final (settings, products) = await (settingsRepository.get(), repository.getAll()).wait;
  if (isClosed) return;
  settings.fold((_) {}, (shop) {
    if (state.input.containsKey(ProductField.minSealed)) return;
    emit(state.copyWith(input: {...state.input, ProductField.minSealed: '${shop.defaultMinSealed}'}));
  });
  ```

  then folds `products` as it folds `result` today. A focus without typing never adds the key (`fieldChanged` ignores
  an equal text), so only typing or clearing keeps the user's value. A `Left` seeds nothing; the field stays empty and
  saves 0.
- `NewProductView` controllers are built in `initState`, before the read lands, so its `BlocListener` becomes a
  `MultiBlocListener` adding `listenWhen: (previous, current) => previous.input[ProductField.minSealed] !=
  current.input[ProductField.minSealed]` → `_syncMinSealed`, the shape of 03's `_syncPhone`: the text through
  `DigitsInputFormatter.grouped`, returned when equal, else set with the caret at the end.

## Invoice (08) change

- `Future<Uint8List> buildInvoicePdf(Invoice invoice, AppLocalizations ar, {required ShopSettings? shop})`.
- The header prints `_text(shop?.shopName ?? ar.appTitle, size: 20, bold: true, align: pw.TextAlign.center)`,
  centred, so a name that wraps centres every line; then, when `final contact = [?shop?.shopPhone, ?shop?.shopAddress];`
  is not empty, a centred `pw.Row` padded 4 on top, aligned to the top, with the phone as
  `_text(phone, size: 9, color: _muted)`, a bare `_text('·', size: 9, color: _muted)` padded 4 on each side between,
  and only the address wrapped in `pw.Flexible(child: _text(address, size: 9, color: _muted))`; then `_rule()`.
  Separate pieces in the right-to-left row (localization.md): the phone has no Arabic letter, so `_text` lays it
  left-to-right, and the row puts it first, at the right, as 08 draws; a long address wraps in its `Flexible`, the only
  flexible child, since `Flex` splits free width evenly between flexible children.
  Every piece passes `pdfText` inside `_text`.
- `InvoiceView` passes `shop: context.read<SettingsCubit>().state.settings` where it first builds `_pdf`. The PDF is
  built once per open; 08 covers the tab bar, so nothing edits settings while it is open.

## Home (01) change

`HomeHeader({super.key, required this.shopName, required this.today})`, `final String shopName` replacing
`context.l10n.appTitle`; data in through the constructor keeps it promotable. `HomeView` wraps its `today` selector in
`BlocSelector<SettingsCubit, SettingsState, String?>(selector: (state) => state.settings?.shopName, …)` and builds
`HomeHeader(shopName: shopName ?? context.l10n.appTitle, today: today)`, so a rename redraws only the hero.

## Strings

New keys, Arabic template with descriptions and English (12). No counts, so no plurals; no «#».

| Key | Arabic | English |
|---|---|---|
| `settingsShop` | بيانات المحل | Shop details |
| `settingsShopSubtitle` | {name} · {phone} | {name} · {phone} |
| `settingsOnInvoice` | على الفاتورة | On invoices |
| `settingsCurrency` | العملة | Currency |
| `settingsCurrencyValue` | جنيه مصري · ج.م | Egyptian pound · EGP |
| `settingsMinSealed` | حد النقص الافتراضي | Default low-stock threshold |
| `settingsMinSealedHint` | للمنتجات الجديدة · بالجراكن | For new products · sealed containers |
| `shopName` | اسم المحل | Shop name |
| `shopPhone` | التليفون | Phone |
| `shopAddress` | العنوان | Address |
| `save` | حفظ | Save |
| `shopSaved` | اتحفظت بيانات المحل | Shop details saved |

**Reused:** `navSettings`, `settingsLanguage`, `languageArabic`, `languageEnglish`, `settingsGallery`, `fieldRequired`
(through `FieldError.required`), `retry`, `genericError` and `databaseError` (through `Failure.localized`), `increase`
and `decrease` (the stepper's tooltips), `optional` (the fields' chip). `appTitle`'s description becomes "The app's
name: the task switcher, the error page, and the shop name until settings load"; `currencySymbol`'s drops "until the
currency setting exists" (the app is EGP only).

## Rules and docs

| File | Change |
|---|---|
| `CLAUDE.md` | Built: `lib/features/settings/` (09: shop data, currency, default threshold; app-scoped `SettingsCubit` in `OilApp`); `AppDatabase` has eight tables, `settings` seeded by `onCreate`; the settings tab is live; the invoice prints the stored name, phone and address; 05 seeds the default. Not built: Excel next, then backup; "Settings has no data yet" and "the invoice prints the shop's name only" go; the issue list gains this issue |
| `architecture.md` | Imports across features: products → settings (model, repository); sales → settings (model, plus the app-scoped `SettingsCubit`/`SettingsState` in `InvoiceView`); home → settings (the app-scoped `SettingsCubit`/`SettingsState` only); settings imports none. App-scoped Cubits: `LocaleCubit`, `SettingsCubit` (started by its registration, closed by its `dispose`), later `BackupCubit`; any view may read one from context, the one exception to "never its ViewModels" |
| `state-management-patterns.md` | Stream-subscribing Cubits: `SettingsCubit` watches one row and carries a write status for the stepper, as `ProductsLoaded` does. A form Cubit that fills a field after `start()` seeds it only while untouched, and the View writes it into the controller in a `BlocListener`, as `_syncPhone` does |
| `localization.md` | The invoice PDF: the header prints the stored name and the phone and address as separate pieces; `appTitle` is the fallback |
| `docs/review/2026-10-03-row-7-widget-audit.md` | Questions: `settings` is one Drift row (name, phone, address, default threshold); the language stays in `LocaleCubit`; the currency is not stored. The tonal icon colour row (09) waits for Excel |
| `docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md` | D9: the app is EGP only and 09 shows the currency read-only, so `MoneyText`'s symbol override has no caller. "Settings live in the database": shop info and the threshold do, the currency does not. Feature table: `ExportButtonGrid` and the backup card wait for their phases |

## Testing

Test paths mirror `lib/`. New `test/support/settings.dart`: `sampleSettings({shopName = 'زيوت التحرير', shopPhone =
'01000000000', shopAddress = 'شارع التحرير، الجيزة', defaultMinSealed = 3})`, `MockSettingsRepository` and
`FakeSettingsCubit extends Cubit<SettingsState> implements SettingsCubit` (records `watch` and `setDefaultMinSealed`,
`push(state)`). The sample name differs from both `appTitle`s, so a stored name never passes for the fallback; only
the database-backed tests (`app_database_test`, `app_router_test`) expect the seeded «محل الجنزوري للزيوت».

`testApp` stays feature-free. Every site that mounts a reader wraps it in `BlocProvider<SettingsCubit>.value`:
`settings_view_test`'s pumps (the language-label tests included), `home_view_test`'s `pump` and its «عرض الكل»
`GoRouter` test, and `invoice_view_test`'s `pump`. `app_router_test`'s `pumpRouter` provides `sl<SettingsCubit>()`
beside `sl<LocaleCubit>()`. `app_shell_test`, `widget_test` and `locale_switching_test` pump `OilApp`, which gets it
from `initializeDependencies` (the first two through `initTestDependencies()`).

| Test | Asserts |
|---|---|
| `test/core/database/app_database_test.dart` (extended) | A fresh database holds one settings row: «محل الجنزوري للزيوت», no phone or address, 3; a second row (id 2) is rejected; −1 written to the seeded row (`db.update(db.settings).write(const SettingsCompanion(defaultMinSealed: Value(-1)))`) is rejected, since any insert already fails on the id |
| `test/features/settings/data/settings_local_data_source_test.dart` | `watch` emits the seeded row; `updateShop` writes all three and null clears phone and address; `updateDefaultMinSealed`; `watch` re-emits after each write; `get` |
| `test/features/settings/data/settings_repository_test.dart` | Mocked data source: `Right` and `Left` per method; `watch` through `guardStream` |
| `test/features/settings/view_model/settings_cubit_test.dart` | Loading → Loaded; `Left` → Error; retry swaps the subscription; `setDefaultMinSealed(4)` calls the repository and emits `inProgress` then `idle`; the same value, −1, 100 and a not-loaded state call nothing; a failure emits `failed` with it, and a second one `inProgress` then `failed` again; a stream emission keeps `write`; `close()` cancels |
| `test/features/settings/view_model/shop_cubit_test.dart` | `start` fills from settings (null → ''); an empty or blank name → `required` on submit, typing clears it; trims and sends blank phone and address as null; `inProgress` → `saved`; a double tap saves once; a failure keeps the input; closed during the save, it emits nothing and the write still lands |
| `test/features/settings/view/settings_view_test.dart` (extended) | Fake Cubit: the spinner; the localized error and retry → `watch`; the shop row's «زيوت التحرير · 01000000000», the name alone without a phone, the info badge and the chevron; the currency row has no chevron and no button semantics; the stepper shows 3, + calls `setDefaultMinSealed(4)`, − is disabled at 0 and + at 99; a pushed `failed` shows the error snackbar; tapping the shop row opens the sheet (`sl.registerFactory` of `ShopCubit` over a mock) and a save shows «اتحفظت بيانات المحل»; the language and threshold titles keep their words at 1.3× and 2×; ar and en at 320 × 640, `expectMeetsGuidelines` |
| `test/features/settings/view/widgets/shop_sheet_test.dart` | Prefilled fields; the phone field is LTR with the phone keyboard and turns «٠١٠» into «010» ungrouped; empty name → «مطلوب»; saving pops `true`; a failure shows the snackbar and stays; ar and en, `expectMeetsGuidelines` |
| `test/features/settings/settings_di_test.dart` | `SettingsCubit` and the repository are shared instances; `ShopCubit` is a factory |
| `test/features/products/view_model/new_product_cubit_test.dart` (updated) | `setUp` builds the Cubit with a `MockSettingsRepository` whose `get()` returns `Right(sampleSettings(defaultMinSealed: 5))`; `start` seeds «5»; a value typed before the read lands is kept; a `Left` leaves the field empty and brands still load; submit saves the seeded value. Without `start()` the field is empty, so `fillMobil` adds `ProductField.minSealed: '3'` and 'a valid form saves litres…' (`_mobil`) and 'grouped whole numbers…' keep `minSealed: 3` |
| `test/features/products/view/new_product_view_test.dart` (updated) | `setUp` stubs `settingsRepository.get()` → `Right(sampleSettings(defaultMinSealed: 5))` for every test, as `pump` always runs `start()`; the «حد النقص» field shows the seeded 5; typing still reaches the Cubit |
| `test/features/sales/view/invoice/invoice_pdf_test.dart` (updated) | `render` takes `shop`. With `sampleSettings()`, a phone only, an address only, neither and `shop: null`, each builds one A5 page; the phone only and the address only each draw more `BT` text objects than neither (the pdf package draws one per word), and both more than either (the « · »); a name with no contact draws different text from `shop: null` |
| `test/features/sales/view/invoice_view_test.dart` (updated) | The previewed PDF is the stored settings': with Loaded `sampleSettings()`, `drawn(rastered().single)` equals `drawn(buildInvoicePdf(sampleInvoice(), ar, shop: sampleSettings()))`; with Loading it equals `shop: null`'s; 'the invoice is always Arabic' builds its reference with the same `shop` |
| `test/features/home/view/widgets/home_header_test.dart` (updated) | The given name as the header, Arabic and Latin |
| `test/features/home/view/home_view_test.dart` (updated) | The hero shows the stored «زيوت التحرير», `appTitle` while settings load, and a new name when settings emit one |
| `test/app/routes/app_router_test.dart` (updated) | The settings tab reads the database (the seeded name); + saves 4 and `/new-product` shows «4»; saving the sheet renames home's hero |
| `test/app/app_shell_test.dart` (extended) | `SettingsCubit` is a shared singleton |

Before the PR: `flutter analyze`, `flutter test`, `flutter build apk --debug`, a sample invoice rendered with
`pdftoppm` and looked at, a whole-branch review with its report in `docs/review/`, and a run on an Android phone in both
languages after clearing the app's data: edit the shop (clear the phone, then the address), step the threshold to 0
and 5 and open 05, print an invoice, and check home's hero.

## Review focus

The five inputs most likely to bite a user:

1. **Clearing the phone, the address or both:** saved as null, never ''; 09's subtitle shows the name alone; the invoice
   drops that piece, and with neither, the whole line.
2. **A blank name** («   »): «مطلوب», nothing saved, and the old name stays on 09, home and the invoice; a padded name
   saves trimmed.
3. **The threshold at its bounds:** − disabled at 0 and + at 99, with the semantics actions to match; 0 seeds «0» on 05,
   which home reads as no alert; existing products keep their own.
4. **05 opened right after a step:** «حد النقص» shows the new default, not 3; a value typed before the read lands stays;
   a cleared field still saves 0.
5. **The printed header with real data:** a Latin name, an address long enough to wrap on A5, words ending in «ي»
   through `pdfText`, and the phone first (at the right).

## Risks

- **Clearing app data once (D1):** an older install has no `settings` table, so 09 shows the error view, home and the
  invoice fall back to `appTitle`, and 05's field stays empty.
- **A failed settings stream hides the whole tab**, the language row included: 09 puts language in the same card as
  the threshold. Retry, or clear the data.
- **The stepper is not optimistic:** each step writes and the stream redraws; two taps inside one write (a few ms)
  count once.
- **05 after a failed read** saves 0 unless the user types; the products read in the same `start()` fails with it.
- **Home's hero swaps at launch:** `HomeHeader` draws on the first frame, before `SettingsCubit`'s first read crosses
  drift_flutter's background isolate, so it shows `appTitle` and then the stored name: on every English launch («El
  Ganzory Oil Shop» → «محل الجنزوري للزيوت»), and in Arabic after a rename. The fallback is the settled answer.
- **Flagged to the design owner:** the undrawn shop editor (D3), the currency row without a chevron (D4), the stored
  name in an English UI and its launch swap (D6), 10's key/value `settings` replaced by one typed row with no language
  and no currency (D1), the backup and Excel cards left out until built, and D7's frame choices.
