# Code review — issue #3 follow-up (row 7)

**Date:** 2026-10-04
**Scope:** `git diff 7eefe56..HEAD` on `3-design-system-core-widget-kit-app-shell-and-app-wide-patterns`
(49 files): the shop-name fix, the money suffix pairings, gallery additions, `SearchText` matching,
the `AppScaffold` rename and the row 7 kit additions.
**Method:** five finders (correctness, removed behaviour, accessibility/RTL/kit rules, tests,
conventions), each finding then given to a sceptic who tried to refute it with the code and a
throwaway probe. 17 findings: 13 confirmed and fixed, 4 refuted. `/simplify` was skipped at the
user's request.

## Fixed

| # | Where | Defect | Fix |
|---|---|---|---|
| 1 | `section_header.dart` | With a trailing control the header was a bare `Wrap`, so in a loose-width parent it shrank to its content and title and control sat together in the middle (reported twice) | The `Wrap` takes the full width |
| 2 | `summary_row.dart` | Same shrink: a centred pill instead of a full-width row | `Container(width: double.infinity)` |
| 3 | `summary_row.dart` | A large amount at 3× text overflowed (`MoneyText` outside a `FittedBox`) | `FittedBox(fit: BoxFit.scaleDown)` |
| 4 | `summary_row.dart` | Success tone drew green700 on green050, 4.47:1 for the 11px symbol | The amount takes the tone only where the tone's text colour is its `onContainer` |
| 5 | `custom_text_input.dart` | The outer `MergeSemantics` swallowed an interactive suffix: a clear button had no stop, no tooltip and no tap for TalkBack/VoiceOver | The label sits on the field's own semantics; the visual label is excluded |
| 6 | `field_label.dart` | An optional field was announced without "optional" | `FieldLabel.spoken` adds it, beside "required" |
| 7 | `custom_icon_button.dart` | A disabled filled button kept its blue fill with a grey400 icon (1.4:1), looking enabled | Disabled filled falls back to the neutral tile |
| 8 | `search_text.dart` | The em dash in "Castrol GTX 20W-50 — 4 لتر" survived folding, so "20W-50 4" never matched | All dash punctuation (`\p{Pd}`) is dropped |
| 9 | `app_icons.dart` | `chevronUp`/`chevronDown` named the glyph, against theming.md's "map by meaning" | Renamed `collapse`/`expand` |
| 10 | `custom_icon_button_test.dart` | The disabled test covered soft and neutral only | Covers outlined and filled too |
| 11 | `summary_row_test.dart` | "large text moves the amount to its own line" never checked the position | Asserts the amount sits below the label; loose-width tests added |
| 12 | `choice_chips_test.dart` | A redundant `ChoiceChips<int>` type argument | Removed; the `<String>` one stays because `selected: null` cannot infer it |

## Refuted

- **The dated spec still says `DetailsScreenScaffold`** — it is a record of what was built then;
  every live reference was renamed.
- **The renamed SectionHeader test pins nothing** — a probe showed the title does truncate and the
  action drops below, and the new large-text test pins the layout.
- **theming.md's "always SemiBold" contradicts `MoneySize.sm`** — the sentence lists four sized
  pairs from Figma nodes; sm is not one of them.
- **`SummaryRow` and `FieldLabel` tests skip `expectMeetsGuidelines`** — neither has a tap target,
  which is all the helper checks.
