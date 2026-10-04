# Code review — issue #3, design system and app shell

- **Branch:** `3-design-system-core-widget-kit-app-shell-and-app-wide-patterns`
- **Range:** `54f2c92..3e1a467` (merge base with `main` → last commit before the review)
- **Tool:** `/code-review` at max effort, with fresh-context verifiers. Every finding was
  probe-confirmed before it was reported.
- **Scope:** `lib/`, `test/`, `.claude/`, `CLAUDE.md`. Generated l10n, `assets/` and
  `docs/superpowers/` were used as reference only.
- **Fixes:** `a1903ac`. Suite 302/302, `flutter analyze` clean.

Each finding was re-graded by its effect on a person using the app. Every fix started as a test
that failed first.

## Fixed

| # | Where | Finding | Effect if shipped | Test (RED → GREEN) |
|---|---|---|---|---|
| 1 | `app_autocomplete_field.dart` | Done called `RawAutocomplete.onFieldSubmitted`, which replaces the typed text with the highlighted (first) option | A cashier types a new customer's name, presses Done, and the sale and its debt attach to an existing customer | `Done keeps what was typed` |
| 2 | `digits_input_formatter.dart` | Decimal mode mapped `,` to `.`, while `AppFormat` shows `,` as the thousands separator | `1,300` is stored as `1.30`, silently | `a comma groups thousands, the way AppFormat shows amounts` |
| 3 | `light_theme.dart`, `custom_text_input.dart` | Error text and the required `*` used `error` (red600) on the grey page: 4.4999:1 | Error copy just under WCAG AA; the suite only checked it on white | `field error text reads on the grey page`, `the required marker reads on the grey page` |
| 4 | `custom_snackbar.dart` | `Semantics(liveRegion)` had no `container: true`, so under `MaterialApp.router` it merged into the full-screen app node | A repeated error message is not announced by TalkBack or VoiceOver | `is announced as its own live region under a router` |
| 5 | `card_container.dart` | `Card`'s default `semanticContainer: true` merged every row, and a header with its body, into one node | A list is one screen-reader stop; a whole card is announced as a heading | `each row is read on its own`, `a header and its body are read separately` |
| 6 | `app_autocomplete_field.dart` | No digit normalisation | `١٠W-٤٠` misses `10W-40` and saves a duplicate product identity, splitting stock | `Arabic-Indic digits match Latin options` |
| 7 | `quantity_stepper.dart` | `Directionality(ltr)` wrapped the whole row, so the value laid out LTR | `2 لتر` reads `لتر 2` in Arabic | `the value reads in the page direction` |
| 8 | `custom_numeric_input.dart` | The field stayed RTL in Arabic | Typing `950.` shows `.950` (reads as 0.950) | `a trailing decimal point stays after the number in Arabic` |
| 9 | `quantity_stepper.dart` | The adjustable node had no label | On a multi-line sale, a screen-reader user cannot tell which line they are changing | `names the line and exposes its actions` |
| 10 | `app_router.dart` | The `StatefulShellRoute` used `builder:`, which go_router 18 builds as a `NoTransitionPage` | The tabs never animate out when a root flow is pushed; contradicted the routing rule | `routes are MaterialPages, so pushes animate` |
| 11 | `state-management-patterns.md` | The stream Cubit sample awaited `cancel()` before re-subscribing | Every Cubit copied from it can strand a live subscription after `close()` | docs only |
| 12 | `app_bottom_sheet.dart` | No `useSafeArea: true` on a scroll-controlled sheet | A tall sheet's drag handle, title and close button sit under the status bar | `a tall sheet stays below the status bar` |
| 13 | `settings_view.dart` | The label was `Expanded` beside a control at full intrinsic width | At 1.3× text on 320 dp, "Language" breaks into "Langua / ge"; at 2.0× it wraps to 8 lines | `settings_view_test.dart` (both locales, 1.3× and 2.0×, real Cairo) |
| 14 | `custom_segmented_control.dart` | Segments were bare `GestureDetector`s | Hardware-keyboard and web users cannot Tab to a segment or pick one with Enter | `a keyboard reaches and picks a segment` |

### How the fixes work

1. The field no longer wires the keyboard action to `onFieldSubmitted`. Only a tap selects an
   option.
2. `,` is dropped in both modes, just like `٬` and spaces. Only `٫` and `.` mark a decimal.
3. Both use `AppTone.danger.colors.color` (`red700`, 5.47:1 on the page). `error` still paints the
   error border.
4. The `Semantics` widget now has `container: true`.
5. `Card(semanticContainer: false)`. A tappable card still merges through its own
   `MergeSemantics`.
6. The field gains a `TextInputFormatter` that runs `DigitsInputFormatter.normalizeDigits`. It is
   length-preserving, so the caret stays put.
7. The row uses `Row(textDirection: TextDirection.ltr)`, so the buttons stay put and the label
   inherits the page direction.
8. `CustomNumericInput` passes `textDirection: ltr` with a `textAlign` that keeps the number at the
   start of the field. `CustomTextInput` gained `textAlign`.
9. New required `semanticLabel`.
10. The shell now uses `pageBuilder: (context, state, shell) => _page(state, MainNavScaffold(...))`.
11. `watch()` keeps the old subscription in a local, assigns the new one, then cancels the old.
12. `showAppBottomSheet` passes `useSafeArea: true`.
13. The row is now a `Wrap(alignment: spaceBetween)`, so the control moves to its own line when the
    two don't fit.
14. Each segment sits in a `FocusableActionDetector` with an `ActivateIntent` action. A focused
    segment draws a 2 px `primary` ring.

## Deferred

| # | Where | Finding | Why deferred |
|---|---|---|---|
| 15 | `light_theme.dart` | `visualDensity` is not pinned, so on desktop platforms, including the web build in a desktop browser, buttons shrink by 8 dp | Minor for a mobile-first shop app: the phone builds are unaffected, and a mouse does not need 48 dp targets. The fix is one line, `visualDensity: VisualDensity.standard`, when desktop web becomes a target. |

## Rulings made while fixing

- **Comma input (finding 2).** The spec's `CustomNumericInput` entry accepted `,` as a decimal
  point, but D9 displays `,` as the thousands separator. D9 wins, because a value typed the way
  the app shows it must round-trip. If that's wrong, a user who types a comma for a decimal gets
  100× the amount, visibly, instead of 1000× less, silently.
- **Snackbar test (finding 4).** The existing Scaffold-hosted test passed before the fix. The new
  test hosts a real `GoRouter`, which is where the merge happens.
- **Settings test (finding 13).** The square test font makes the control wider than the card, so
  the settings test loads real Cairo. The gallery test's loader moved to
  `test/support/pump_app.dart` as `loadAppFonts()`.

## Rules updated

`widgets.md`, `routing-and-navigation.md`, `theming.md`, `localization.md` and
`state-management-patterns.md` now record each fixed behaviour. That covers the comma rule, the
numeric field direction, the danger-tone error text, the `Wrap` label pattern, keyboard focus
through `FocusableActionDetector`, and the shell's page builder. A future screen inherits the fix
instead of rediscovering the bug.
