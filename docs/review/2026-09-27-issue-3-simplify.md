# Simplify pass — issue #3, design system and app shell

- **Branch:** `3-design-system-core-widget-kit-app-shell-and-app-wide-patterns`
- **Range reviewed:** `54f2c92..e8172f0`, `lib/` and `test/` only. Generated l10n, `assets/` and
  `docs/` were excluded.
- **Tool:** `/simplify`, with four read-only reviewers in parallel: reuse, simplification,
  efficiency and altitude. I merged their findings where two or more pointed at the same
  mechanism, then applied them myself.
- **Commit:** `bfa86d7`.
- **Result:** 33 files including two rule docs, +226 / −268 lines. `flutter analyze` clean, suite 302/302.
- **Constraints checked on the applied diff:** no comments were added, no redundant type
  arguments, and no literal bidi characters. `app_format.dart` keeps its `‎`/`⁨`/`⁩`
  escapes.

## Applied

### Tokens and theme
| Change | Found by | Why |
|---|---|---|
| `ToneColors` gains `onSolid`. The button, icon button, badge and snackbar read it instead of `AppColors.white`. | reuse, altitude | Six sites encoded "text on a fill is white" by hand, against the tokens-only rule. The value is unchanged, and `app_tone_test` now pins `onSolid` on `solid`. |
| The tone records are `const`. | efficiency | Every `tone.colors` read allocated a fresh five-field record. |
| `titleSpacing` and `actionsPadding` move from `DetailsScreenScaffold` into `appBarTheme`. The scaffold keeps only the `s8` override when the route can pop. | altitude | They belong to the one app bar's theme. |

### Widgets
| Change | Found by | Why |
|---|---|---|
| `DetailsScreenScaffold` body: `SafeArea(top: false, bottom: bottomBar == null, …)` → `SafeArea(child: body)`. | altitude | `Scaffold` already strips the body's top padding under an app bar, and its bottom padding under a `bottomNavigationBar`. |
| `DetailsScreenScaffold` reads `ModalRoute.canPopOf(context)` instead of `ModalRoute.of(context)?.canPop`. | efficiency | It depends only on `canPop`, not on every route aspect. |
| `CustomTextInput` aligns a forced `textDirection` to the page's start itself. `CustomNumericInput`'s ternary and the one-caller `textAlign` param are gone. | altitude | The widget that owns the direction override owns its alignment. The one visible change is in the debug gallery: its LTR phone sample now sits at the start in Arabic, like the price field. `custom_text_input_test` pins it. |
| `DigitsInputFormatter.asciiDigits` replaces the private formatter in `app_autocomplete_field.dart`. | altitude | A general-purpose formatter doesn't belong privately in one widget file. |
| `DigitsInputFormatter`'s separator and integer regexps are `static final`. | efficiency | They were rebuilt up to three times per keystroke. |
| `AppFormat.decimal` reuses one `NumberFormat`. `QuantityStepper` formats its label once per build instead of twice. | efficiency | A new `NumberFormat` was built per call, four times per tap. |
| The autocomplete options use `ListView.builder`. | efficiency | All n option rows were rebuilt per keystroke, per highlight move and per frame while the field moved. Now only the visible rows are built. |
| The snackbar's slide is a `static final` `Tween.chain(CurveTween)` driven once. Removing the previous entry is now `_current?..remove()..dispose()`. | efficiency, simplification | Each build allocated an undisposed `CurvedAnimation` listener on the controller. |
| `AppSearchBar` calls `setState` only when the field flips between empty and non-empty. | efficiency | Only the clear button depends on it. |
| `DividedList` builds on `SectionCard(padding: …)`. | reuse | It re-assembled exactly `SectionCard`'s tree. |
| The five `NavigationDestination`s are a loop over `(icon, label)` records. | simplification | Copy-paste, 22 lines → 9. |
| Dropped the aliases `fixedWidth`, `summary` and `bottom` in `CustomElevatedButton`, `FormFooter` and `AppBottomSheet`. | simplification | Null promotion didn't need them; the targets accept nullable values. |
| Dropped inferred type arguments: `GlobalKey<NavigatorState>`, `CustomSegmentedControl<Locale/String>` and `AppAutocompleteField<String>`. | simplification | The user's no-redundant-annotations rule. |
| The gallery's `_openSheet` returns the sheet's future, without an `async` wrapper or a shadowing `context` parameter. | simplification | — |
| `registerLicenses` and `loadAppFonts` build their paths with `AssetsDir.fontsDir`. | reuse | The helper existed and was bypassed. |

### Tests
| Change | Found by | Why |
|---|---|---|
| `test/support/pump_app.dart` gains `testRouterApp`, `launcherApp` and `navLabel`. | reuse, altitude, simplification | The router app was built three times, the tap-to-open host five times across three files, and the nav-label finder twice. |

## Rejected

| Candidate | Found by | Why not |
|---|---|---|
| One `SemanticInkWell`/`InkTap` primitive for `MergeSemantics(Semantics(button, InkWell))` in `CardContainer`, `AppListTile` and the autocomplete options | reuse, altitude | Three 5-line stacks. A new public kit primitive brings a catalogue entry, a gallery section and a test (`widgets.md`) for no behaviour gain, and the rule is already written down. |
| Build `MetricTile`'s bordered style on `SectionCard` | reuse, altitude | It isn't pixel-identical: a `Container`'s `Border.all` adds 1 px to its padding and a `Card`'s border doesn't. Matching it needs a `+ 1` fudge, which is worse than the drift it would prevent. |
| Button themes carry `bold14`/18 so the theme matches `CustomElevatedButton`'s default | altitude | The kit sets its text style and icon size for every size, and features never use raw Material buttons. It would only matter for a future Material-internal button, and it means reworking the three button themes and their test. |
| One `ThemeData.materialTapTargetSize` instead of four per-button `tapTargetSize`s | reuse | `light_theme_test` deliberately pins each button theme's tap target. The global would mean rewriting that test to get the same result. |
| Delete `app_spacing_test` | simplification | The test catches a token whose value drifts away from its name (`s16 = 18`), which is exactly the lie a value-named token must not tell. |
| `textColor(tester, text)` and `materialIn(type)` test helpers | reuse | Each replaces a one-line lookup, so the helper saves almost nothing. |
| Route `AppSearchBar` through `DigitsInputFormatter.asciiDigits` | altitude (flagged as a trap) | It would change the visible text: the search box keeps the digits the user typed and only the emitted query is normalised. |
| Merge the four placeholder tab views | simplification | One view per feature, pinned by `find.byType` in tests. Each diverges with its first real feature. |
| Remove parameters no caller uses yet (`obscureText`, `debounce`, `maxDecimals`, `symbol`, `headerAction`, …) | simplification | They are named in the spec for parity with wakil. |

## Unchanged, confirmed at the right depth

- `QuantityStepper`'s `Row(textDirection: ltr)`.
- `Card(semanticContainer: false)`.
- `useSafeArea` in `showAppBottomSheet`.
- The danger tone for field error text: `error` stays `red600` for the border.
- The raw `IconButton` in the snackbar and search bar: `CustomIconButton` forces a 36 dp square and its plain style is grey.
- `SheetDragHandle`, and the overlay snackbar (D11).
- `AppAutocompleteField` staying stateful: `RawAutocomplete` needs a focus node alongside the controller.
- The `late final OverlayEntry entry;` split: the one-statement form fails `referenced_before_declaration`.
