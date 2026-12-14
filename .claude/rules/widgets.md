---
description: Core widget kit catalogue — check before writing any widget; kit rules, tone meanings, admission, gallery and tests
paths: ["lib/core/widgets/**/*.dart", "lib/app/widgets/**/*.dart", "lib/features/**/view/**/*.dart"]
---

# Widgets

Ported from wakil's `core-widgets.md`; named `widgets.md` because it covers `lib/core/widgets/`
and `lib/app/widgets/`. Design and reasoning:
`docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md`.

**Before creating ANY widget, check this list. If a match exists, use it.** Features never use
a raw `FilledButton`, `OutlinedButton`, `TextButton`, `IconButton`, `TextField`,
`SegmentedButton`, `ChoiceChip`, `SnackBar` or `showModalBottomSheet` — the kit wraps each one.

The kit has one raw Material control, `Switch`, and only `AppSwitchTile` builds it, so a feature draws a
switch row through the tile (05's two rows, and 03's oil-change reminder).

Two screens open Material's own `showDatePicker` from a tonal `CustomElevatedButton` with
`AppIcons.calendar`: the old-debt form's date (today at most) and `ReminderChoices`' «اختار يوم» (03 and
08's reminder sheet: the day after the sale to a year on, opening on the stored day clamped into those
bounds). The kit still has no date field: each caller is that kit button and one `showDatePicker` call. The
calendar draws Flutter's Arabic digits, not `AppFormat`'s Latin ones.

## Catalogue

### Scaffolding
- **MainNavScaffold** (`app/widgets/`) — the 5-tab shell (`navigationShell`)
- **CustomBottomNavBar** — the tab bar (`currentIndex, onDestinationTap`)
- **AppScaffold** — every screen but the home tab, whose blue header replaces the app bar and paints under the status bar: `HomeView` builds a plain `Scaffold`, and `HomeHeader` asks for light status-bar icons through its own `AnnotatedRegion`; back button only when the route can pop (`title, subtitle, actions, body, bottomBar`)
- **FormFooter** — sticky bottom bar, primary first; beside a `leading` summary the primary is capped at 65% of the width; a `caption` the caller styles sits just above the primary, aligned with its end; `primaryTone` tones the primary button (`onPrimary, primaryLabel, primaryIcon, primaryTone, onSecondary, secondaryLabel, secondaryIcon, leading, caption, isLoading, decorated`)

### Buttons
- **CustomElevatedButton** — every text button; `tone` recolours filled, tonal and text, never ghost; a tonal button with a tone draws its icon in the tone's `color` and its label in `onContainer` (09's green icon over a dark label); `CustomElevatedButton.iconSize` (18) sizes the icon and the spinner, for a caller that measures a button (`onPressed, child, icon, variant: filled|tonal|ghost|text, size: compact 36|regular 40|xl 48, tone, width, isLoading`)
- **CustomIconButton** — every icon-only button, tooltip required; `tone` colours soft and filled (info when unset), and outlined draws its icon in the tone's colour only when one is given, so the app bar's back button stays dark (`icon, onTap, tooltip, style: soft|filled|neutral|outlined|plain, tone, size`)

### Inputs
- **CustomTextInput** — a forced `textDirection` still aligns to the page's start, and when it differs from the page's, gaining focus puts the caret after the text, so a first tap beside a right-aligned number in Arabic types after it, not before; a tap while focused places the caret where it lands; `emphasized` draws the value large and bold in a taller field (`label, controller, isRequired, isOptional, hint, helper, errorText, validator, keyboardType, prefix, suffix, textDirection, onChanged, onSubmitted, focusNode, textInputAction, emphasized`)
- **ContactPhoneButton** — the `suffix` of a phone field: opens the phone's contacts and writes the picked number, cleaned by `contactPhone`, over whatever the field holds; a closed picker, a failed one or an unmounted button changes nothing (`controller, pick`)
- **PhoneField** — a `CustomTextInput` for a phone: optional, `01xxxxxxxxx` hint, left to right, ASCII digits, ending in `ContactPhoneButton`; `label` defaults to «رقم التليفون», and a `warning` shows under it while the field is empty (03, 08's reminder sheet, the new-reminder screen and the new-supplier sheet) (`controller, pick, label, warning`)
- **CustomNumericInput** — normalises Arabic-Indic digits; a comma groups thousands, never a decimal point; a whole-number field (`allowDecimal: false`) groups thousands while it is typed and keeps the caret after the same digit; the number lays out left-to-right, aligned to the start (`label, controller, allowDecimal, prefix, suffix, suffixIcon, emphasized, …`)
- **AppSearchBar** — owns the debounce (`onChanged, hintText, debounce`)
- **AppAutocompleteField<T>** — normalises digits; filter options with `AppAutocompleteField.matches(option, query)`, which finds the query anywhere in the name and ignores case and Arabic spelling variants (`SearchText.fold`); Done keeps the typed text and hands it to `onSubmitted`; only a tap or the caller picks an option, as 03b picks an exactly typed barcode (`label, controller, optionsBuilder, displayString, onSelected, onSubmitted, isRequired, isOptional, hint, helper, errorText, prefix, suffix`)
- **FieldLabel** — a field's label row (red star when required, the optional chip) above a control that is not a text field; `CustomTextInput` draws its own (`label, isRequired, isOptional`)
- **ChoiceChips<T>** — quick-fill pills under a field, solid when selected; they wrap (`label, options, selected, onSelected`)
- **CustomSegmentedControl<T>** — keyboard-focusable (`selected, segments, onSegmentChanged, compact`)
- **QuantityStepper** — buttons always left-to-right, the value in the page direction; `semanticLabel` names the line it changes; `framed` draws a field-shaped track as tall as `CustomSegmentedControl`'s that fills its slot, the buttons at its ends; `format` words a value for a stepper whose counts are not its numbers (03b's litres) (`semanticLabel, value, onChanged, min, max, unit, framed, format`)
- **AppSwitchTile** — a switch row: `AppListTile`'s trailing `Switch` under `MergeSemantics`, so the label, hint and toggle are one stop; the switch is the tap target, not the row; a null `onChanged` disables it (`title, subtitle, value, onChanged`)

### Surfaces and data
- **CardContainer** — not a semantics container, so its rows stay separate stops (`child, margin, onTap`) · **SectionCard** (`child, padding`) · **DividedList** — a header gets no divider under it (`header, children`)
- **SectionHeader** — a trailing control moves below the title under large text (`title, badge, trailing`)
- **AppListTile** — `badge` ends the title line, `meta` is a third line the caller composes; a tappable row ends in a chevron unless `showChevron: false`, which keeps the tap and the button semantics; `onLongPress` is also a screen-reader action, but a keyboard cannot reach it, so a row whose menu hangs on a long press opens the same menu on a tap, as the reminder rows do (`title, subtitle, meta, badge, leading, trailing, onTap, onLongPress, showChevron`)
- **CustomBadge** (`text, tone, solid, icon`)
- **MoneyText** (`amount, size: sm|md|lg|xl|xxl, tone, inlineStyle, symbol`)
- **SummaryRow** — a sheet's computed total above its button, in a tone's container; one stop (`label, amount, tone, badge`)
- **MetricTile** — `inlineMoney` draws the amount and its symbol as one line at the value's size (`label, value | money, icon, caption, tone, style: bordered|filled|tinted, large, inlineMoney`)
- **PeriodNavigator** — a period's title over its subtitle as one node between previous and next arrows that mirror in RTL; a null `onNext` disables next; 02's `DayNavigator` and «الأرباح» use it (`title, subtitle, previousTooltip, nextTooltip, onPrevious, onNext`)
- **CalloutPanel** (`tone, title, icon, body, child, actions`)

### Feedback
- **showAppBottomSheet · AppBottomSheet · SheetHeader · SheetDragHandle** — root navigator, below the status bar; drops the focus before it opens, so closing it never puts the keyboard back on the field typed in before (03's customer after 03b's «إضافة للفاتورة»); `enableDrag: false` for a sheet that must not close mid-write (the void sheets), with `PopScope` for back and the barrier and `showHandle: false` so no grab bar promises a drag (`title, subtitle, icon, tone, headerAction, showClose, showHandle, footer, child`)
- **CustomSnackBar.showSuccess · showError** — its own live-region node; its time runs only while the app is resumed and starts over in full on resume, so an undo outlasts a trip to WhatsApp (`message, duration, actionLabel, onAction`)
- **CustomErrorView** (`message, onRetry, icon`) · **CustomEmptyView** (`title, message, icon, action`) · **ScrollableCenter** (`child, padding`)

The debug-only gallery (Settings → "معرض المكونات", or `/gallery`) shows every one of them in
both languages.

## Rules for kit widgets

- Data in through the constructor, events out through callbacks. No `context.read`/`watch`,
  no `sl<T>()`, no feature imports.
- Strings arrive localized; default labels come from `context.l10n` inside `build`.
- Tokens only: `context.colorScheme` or `AppTone`, `TS`, `AppRadii`, `AppSpacing`, `AppIcons`.
  No hex, no bare radius, no bare padding or gap number, no `Icons.*`.
- Colour, shape and padding belong to the component themes in `light_theme.dart`; a widget
  picks variant, size and tone. Per-instance tone is the one colour a widget sets itself.
- Directional insets and alignment only; children in logical order.
- Every interactive element has a 48 × 48 hit area and a semantic label; icon-only controls
  take a `tooltip`. Group a row's texts and tap with `MergeSemantics`.
- Heights are minimums (`BoxConstraints(minHeight:)`), so text scaling grows a control.
- Values that can outgrow their box (money in tiles and footers) sit in
  `FittedBox(fit: BoxFit.scaleDown)`.
- A label beside a control sits in a `Wrap` with `WrapAlignment.spaceBetween`, so large text
  moves the control to its own line instead of breaking the label mid-word.
- A tappable element built without a Material button is still reachable with Tab and fires on
  Enter: wrap it in `FocusableActionDetector` with an `ActivateIntent` action.

## Tone meanings

| Meaning | Tone |
|---|---|
| آجل (deferred payment): its badge and label | `warning` |
| كاش, sale mode, "on the invoice" | `info` |
| errors, negative stock, shortage threshold | `danger` |
| an amount still owed (الباقي آجل, المتبقي, يفضل) | `danger` |
| plate, optional, other meta, «اتبعت» on a sent reminder, the count of «من غير رقم» reminders | `neutral` |
| success feedback | `success` |
| WhatsApp: 07's button, 08's «واتساب», the send sheet's icon and the reminder rows' «واتساب» | `success` |
| a backup waiting for the internet (09's status line) | `warning` |
| a backup that failed (09's status line) | `danger` |
| a loss («خسارة» on the profits hero and home's row, a losing day's net) and the profits screen's expenses | `danger` |
| the last backup made, and the backup card's icon | `success` |
| a voided sale or collection («ملغاة»), and the void sheets' header and confirm | `danger` |
| a reminder's due badge when it is overdue | `danger` |
| a reminder's due badge when it is due today, and the count on home's «معادهم للتغيير» card and 02's row | `warning` |
| a reminder's due badge while it is still ahead | `info` |

## Admission to `core/widgets/`

A widget joins the kit when the design shows it in **two or more features** (03 and 03b are one
feature). Otherwise it lives in `features/<f>/view/widgets/` and is promoted on its second real
caller.

`PhoneField` was promoted that way: sales drew it first (03, 08's reminder sheet, the new-reminder screen), and
the new-supplier sheet was its second feature.

The row 7 audit (`docs/review/2026-10-03-row-7-widget-audit.md`) lists the kit parameters and
feature-local widgets each feature still needs. Read its rows for a feature before building it.

## Adding a kit widget

1. Add it to the catalogue above.
2. Add a section to `lib/app/gallery/gallery_view.dart`.
3. Add `test/core/widgets/<file>_test.dart` that loops over `testLocales` and calls
   `expectMeetsGuidelines` from `test/support/pump_app.dart`.

`expectMeetsGuidelines` checks tap targets and labels. Pass `contrast: true` only for a Latin
text sample: the text-contrast guideline samples rasterised glyphs and misreads Arabic and small
text. Colour pairs are pinned exactly by `color_contrast_test.dart` and `app_tone_test.dart`.
