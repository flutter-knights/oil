# Audit — backup / restore-confirm-sheet «ترجّع النسخة دي؟»

Destructive confirm sheet, opened after a copy is chosen in backup-copies-sheet. `showAppBottomSheet<bool>`;
`pop(true)` runs `cubit.restore(copy)`. Two real variants: `pending:false` and `pending:true`.

**No `before/` folder and no Figma frame** (`figma_frame:'—'`, `figma_captured:false`) — audited from code + ARB.
**Scope-note vs code mismatch:** the task text says title «استرجاع النسخة؟», primary «استرجاع», "FormFooter primaryTone
DANGER". The code says title «ترجّع النسخة دي؟», primary «استرجاع نسخة», header `AppTone.warning`, and `FormFooter` has
**no tone parameter at all** (form_footer.dart:7-31). The scope notes are script text, not a spec — audited the code.

## P0 — destructive action has no danger signal in the pending case

| # | Finding | Evidence |
|---|---|---|
| 1 | When `pending:true`, data is lost, yet the one true data-loss line «في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.» is `TS.regular13` red — same size/weight as the grey body right above it, distinguished by **colour alone** (WCAG 1.4.1). It sits over a **blue** "go" button, so nothing reads as destructive. | restore_confirm_sheet.dart:40-49 |
| 2 | Primary «استرجاع نسخة» renders default `filled` blue (`FormFooter` passes no `tone`; `CustomElevatedButton` defaults to `filled`/no tone) — identical to an ordinary "save". A fast tap at the counter wipes the phone's data with the same affordance as a confirm. | form_footer.dart:37-44; restore_confirm_sheet.dart:28-34 |

Fix is one parameter, not a redesign: `CustomElevatedButton` already takes `tone` (custom_elevated_button.dart:27);
`FormFooter` only needs to pass a `primaryTone` through. Restore is the app's **only** destructive confirm, so there is
no sibling pattern to break. In the `pending:true` state the warning line should also carry the warning glyph (&#xe193;)
and SemiBold weight so it isn't colour-only.

## P1 — mixed/ambiguous tone, weak hierarchy

| # | Finding | Evidence |
|---|---|---|
| 3 | Three tones at once: amber header icon (`AppTone.warning`), a red pending line (`AppTone.danger`), a blue primary. widgets.md's tone table (76-90) reserves `danger` for "errors… loss" and `warning` for آجل / a backup waiting on the net — it has **no row for a destructive confirm**. Pick one: `danger` for an irreversible wipe. | restore_confirm_sheet.dart:27,48; widgets.md:76-90 |
| 4 | In `FormFooter` the primary is the **first** (right, RTL) of two equal `Expanded` halves, so the eye/thumb lands on the destructive action first; «إلغاء» (the safe default) gets equal weight on the left. For a wipe, the destructive button should not be the resting-thumb target. | form_footer.dart:75-92 |
| 5 | When `pending:false` the phone already holds the newest Drive copy, so the restore is reversible — but the body copy and a blue button give the two states an identical, flat presentation; the genuinely-dangerous `pending:true` state looks the same. | restore_confirm_sheet.dart:35-50 |

## P2 — copy + polish

- **Register drift:** title uses the Egyptian verb «ترجّع»، the button the MSA noun «استرجاع نسخة» (also the generic
  settings-card label). *Proposed* (not a reword of a protected term): primary → «رجّع النسخة» to match the question's voice.
- **Subtitle thin:** shows only the copy's day+time («النهارده 2:14 م»); `BackupCopy.size` exists and could reassure which
  copy is being restored. Minor — the pick already happened in the previous sheet.
- **Text-scale risk (check at render):** each footer half ≈165px; «استرجاع نسخة» at bold15×1.3 likely fits but verify it
  doesn't ellipsize.

## Accessibility (WCAG 2.1 AA)

| Element | FG / BG | Ratio | Pass |
|---|---|---|---|
| Body `onSurfaceVariant` grey500 `#6B7280` on sheet white `#FFFFFF` (bottomSheetTheme, light_theme.dart:154-156) | — | 4.83:1 | ✅ |
| Pending line `danger.color` red700 `#C42020` on white | — | 6.9:1 | ✅ (uses the 700 ink correctly) |
| Title grey950 on white; primary label white on blue600 fill | — | pass | ✅ |

- Touch targets: both footer buttons `ButtonSize.xl` = 48px ✅. No close button (`showClose:false`) — fine for a confirm;
  dismiss via scrim/drag.
- Semantics: title wrapped `Semantics(header:true)` ✅; reading order title → subtitle → body → warning is logical.
- **1.4.1 use of colour:** the pending warning is distinguished only by red (see P0 #1).

## What works

- Body copy «كل بيانات المحل… هتتمسح وتتبدّل ببيانات النسخة دي.» states the consequence plainly, in the app's Egyptian
  register; the pending warning is **correctly scoped** to the only state that actually loses data — keep that logic.
- Contrast is clean because the sheet is white, not the grey page — all inks pass, red uses the 700 ink.
- Reuses the kit end-to-end (`AppBottomSheet` + `FormFooter`), RTL-correct (`EdgeInsetsDirectional`, `crossAxis start`),
  Latin digits, no currency — nothing bespoke to maintain.

## Skills used

design:design-critique · design:accessibility-review · design:ux-copy
