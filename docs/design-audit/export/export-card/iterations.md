# export/export-card — iterations

## Variant A


Surface: the «تصدير Excel» card inside the Settings frame. Family A. States: `ready`, `exporting`.
Skills: frontend-design:frontend-design, design:ux-copy, design:design-critique.

## Plan (frontend-design pass)

Brand is fixed (royal blue, Cairo, Lucide, light-only). This is Operate-mode chrome, not a hero page —
the "boldness in one place" is the **ScopeExportGrid**: the five file buttons split into two
caption-labelled scope groups, rhythm unified with the backup card directly above. Everything else
(app bar, prefs, shop, backup) is quiet, matched 1:1 to the settings-A sibling so the two cards read as
one component column.

- **Color:** code tokens only. Export buttons = success-container fill, grey950 label, green700 icon
  (audit "what works" inks, ~16:1 / >3:1). No new vars.
- **Type:** Cairo. Card title `bold15` (0.9375rem/700); caption + scope labels `regular/semi 12`
  (0.75rem); button labels `semi14` (0.875rem/600). rem for text, px for the rest.
- **Layout:** full settings screen; export card is the live subject.
  ```
  [ تصدير Excel            ]  header (bold)
  [ كل زر بيعمل ملف Excel… ]  caption (P1 fix)
  النهارده                     scope label
  [ المخزون ][ النواقص ][ العملاء ]  flex grid, ≥48px
  الشهر ده                     scope label
  [ المبيعات ][ الأرباح ]       flex grid, ≥48px
  ```
- **Principles:** scope is the invisible axis in the code (today vs month) — surface it as the two group
  labels (P1). Unify button height (48px) + gap (s8) with backup card (P2 #2/#3). Exporting = all five
  disabled via one gate; the pressed one swaps its icon for a **success-tone** spinner, not the theme
  blue (P2 #4), and keeps its label.

## Review against brief (anti-generic)

- No ALL-CAPS eyebrow, no 01/02 numbering, no middle-dot chains, no gradient pills, no emoji — scope
  labels are plain Arabic words («النهارده»/«الشهر ده»), reused ARB, not decoration.
- Not the SaaS-card kit: one shadow level, tonal surfaces on the grey page, one radius ladder (AppRadii).
- Caption is real guidance («كل زر بيعمل ملف Excel ويفتح المشاركة»), end-user voice, matches backup's note.
- Boldness spent on the one grid; the rest stays disciplined and matches the sibling.

## Iterations

- **iter 1** — Built both states on the settings-A host frame, rendered `--full` + 1.3×.
  Saw: `ready` card reads cleanly — title, caption, «النهارده» trio, «الشهر ده» pair, rhythm matched to
  the backup card above; `exporting` shows the four locked buttons greyed (token fill, not opacity) and
  the pressed «المبيعات» keeping its success tone with a green-tone spinner; 1.3× holds both rows on one
  line each, no orphan, no clip, no overflow (exit 0).
- **iter 2** — Spinner track was invisible (success-container on success-container) → only a quarter-arc
  showed, readable as a stray glyph. Changed to a three-quarter arc (`--c-success-ink`, inline-start
  transparent) matching an indeterminate `CircularProgressIndicator`. Reverted the busy caption to the
  mandated «كل زر بيعمل ملف Excel ويفتح المشاركة» (no second ARB key). Busy accessible name → the real
  `l10n.loading` «جاري التحميل» (matches `semanticsLabel`). Re-rendered exit 0; the exporting single render
  now reads unmistakably as "«المبيعات» working, the other four locked".

## Rubric (1–5)
hierarchy 5 · brand 5 · RTL 5 · a11y 4 (disabled-button ink is muted by design) · density 5 ·
Flutter cost 4 (needs per-tone disabled colours + two Rows) · perf risk 5 (one CSS spinner, one shadow).

## Audit coverage
- **P1 (no scope cue / caption)** → FIXED: caption «كل زر بيعمل ملف Excel ويفتح المشاركة» + two scope
  groups «النهارده» (stock/shortages/customers) / «الشهر ده» (sales/profits), reusing `dayToday` + `homeThisMonth`.
- **P2 #2 (rhythm diverges from backup)** → FIXED: one 48px button height + `s8` gap, shared `.btn` with backup.
- **P2 #3 (uneven runSpacing)** → N/A: two explicit rows, even gaps — the single-`Wrap` ambiguity is gone.
- **P2 #4 (blue spinner on grey)** → FIXED: pressed button keeps success tone + a `--c-success-ink` spinner;
  locked buttons styled with tokens (surface fill + on-surface-variant ink), not theme-default grey.
- **P2 #5 (a11y per-control)** → FIXED: each button `aria-label` «تصدير {X} كملف Excel» (Semantics hint); busy = «جاري تصدير المبيعات».
- **P2 #6 (text-scale wrap)** → verified at 1.3×: labels `maxLines:1` (nowrap + ellipsis), one row each, no clip.
- **"What works" kept:** success inks (grey950 on green050, green700 icon), ≥48px padded tap target, one-gate disable of all five.

## Mapping notes (for the decision stage)
- **State names collide with the cubit.** Mockup `ready` = cubit `idle` (buttons enabled). Mockup `exporting`
  = cubit `inProgress` **and** `ready` (buttons stay disabled until `done()` after the OS share returns).
  One `BlocListener` gate on `state.isBusy`. The Android share sheet is an OS surface — not drawn here.
- **Group layout.** Today's code is one `Wrap` with a computed 1–3 column count. Family A replaces it with
  **two `Row`s of `Expanded` buttons** grouped by scope (`flex:1 1 0`), so the trio and the pair never
  reflow and never orphan a button at 1.3× — this is the Flutter build, not a width-measuring `Wrap`.
- **One new ARB key** for the caption «كل زر بيعمل ملف Excel ويفتح المشاركة» (none exists; grep found
  nothing). Scope labels reuse `dayToday` / `homeThisMonth`; the busy spinner's accessible name reuses
  the existing `loading` «جاري التحميل».
- **Inherited host chrome (not edited — flag only):** from settings-A, the address line uses a spaced em
  dash «— الجيزة» and the phone «010 0000 0000» reads placeholder-ish (brief rule 8/11 tells). These are
  settings-A's to resolve at the decision stage, not this surface's.
- **Kit extension (align settings-A at decision):** `CustomElevatedButton` needs **per-tone disabled colours**
  and the tone must **stay on while `isLoading`** (audit P2 #4) so the spinner is tone-coloured, not blue600.
  Both mockups share the export markup/CSS verbatim; the `<bdi>Excel</bdi>` in title+caption, the per-button
  aria-labels, and the disabled/spinner styles are the deltas settings-A should pick up.

## Skills used
`frontend-design:frontend-design`, `design:ux-copy`.

## Variant B


Family B = conservative evolution. Keep the exact card the shop knows (one `SectionCard`,
`SectionHeader` «تصدير Excel», a block of tonal-success spreadsheet buttons). Fix only the audit's
P1 + the two cheap P2s the directions name, inside existing kit params. No new surface, no period
picker (spec D5). Rendered inside the settings frame (shop card, prefs card, backup card, export
card, bottom nav) so the two injected cards read as one component.

Skills: `frontend-design:frontend-design` (plan → review below), `design:ux-copy`.

## Plan (frontend-design pass 1)

Brand is fixed (blue600/blue700, Cairo, light-only, Lucide) — this is an Operate-mode utility card,
not a greenfield identity. Boldness is spent on the one P1: making **scope legible** without adding
chrome.

- **Color:** unchanged. Buttons stay tonal `success` (`green050` fill, `grey950` label, `green700`
  icon — the ~16:1 / 4.5:1 inks the audit's "What works" keeps). Group labels + caption in
  `grey500` (onSurfaceVariant). No new tone, no new colour.
- **Type:** `TS.bold13` button labels, `TS.bold13` section header, `TS.regular12` caption +
  `TS.semi12` group labels (onSurfaceVariant). Latin-free except «Excel» in the title (`<bdi>`).
- **Layout:** header → one-line caption → two labelled scope groups.

```
┌ SectionCard ─────────────────────────────┐
│ تصدير Excel                                │  SectionHeader
│ كل زر بيعمل ملف Excel ويفتح المشاركة        │  caption, grey500
│                                           │
│ النهارده                                   │  group label
│ [▦ المخزون][▦ النواقص][▦ العملاء]          │  3-up wrap
│                                           │
│ الشهر ده                                   │  group label
│ [▦ المبيعات][▦ الأرباح]                     │  2-up wrap
└───────────────────────────────────────────┘
```

- **Scope cue = the two group labels**, reusing existing ARB `dayToday «النهارده»` /
  `homeThisMonth «الشهر ده»` (the audit's named fix). The caption explains the universal behaviour
  («كل زر بيعمل ملف Excel ويفتح المشاركة»), mirroring backup's own `backupNote` line so the two
  cards rhyme. This also physically separates today-scope from month-scope buttons — scope becomes
  visible without a new icon or a second tone.
- **Rhythm unified with backup (P2-2/P2-3):** every button `min-height:48px`, gap + runSpacing both
  `s12`, matching the backup card's `Row spacing:s12` directly above. Kills the "two adjacent cards,
  different components" read and the accidental uneven `Wrap` gaps.

## Review against the brief (frontend-design pass 2)

- Would I produce this for any card? No — the two-group split is specific to export's real scope
  split (3 snapshot-today files vs 2 month files from the inventory/audit), not decoration. Kept.
- Generated-design tells check: no ALL-CAPS eyebrow (group labels are sentence-case Arabic nouns,
  the app's own words), no `01/02` numbering (the 5 files are not a sequence), no middle-dot meta
  chain, no gradient pills, no emoji. Caption is a plain helper line, not a tagline.
- Boldness-in-one-place: the only new thing is the scope split; everything else is the shipped kit
  verbatim. Chanel's "remove one accessory" → dropped any per-button scope badge (the group label
  already carries scope; a badge would double it).
- Conservative-family discipline: one `SectionCard`, no new widget, no period picker. The only code
  deltas are two reused ARB strings (`dayToday`, `homeThisMonth`) + one new caption string + the
  `size`/`runSpacing` params — each a one-line add. **P2-4 (spinner tone) is deferred**, not applied
  (kit-level, outside the conservative remit).

## States

- `ready` — all five buttons enabled (tonal success). Caption + both group labels shown. (This is
  the cubit's **idle** status; the code's `ExportStatus.ready` — share sheet open — also keeps all
  five disabled and looks identical to `exporting`, so don't map the state name to that enum.)
- `exporting` — one `BlocListener` gate: all five disabled; the pressed one («المبيعات») shows the
  spinner where the icon was, the other four go muted/disabled. Drawn as the **current kit
  behaviour** (disabled grey + the kit's blue spinner) so the decision stage sees the P2-4 issue;
  P2-4's tone-coloured-spinner fix is deferred, not applied.

## Audit fixes mapped

| audit | fix in variant B |
|---|---|
| P1-1 no scope cue / no caption | caption «كل زر بيعمل ملف Excel ويفتح المشاركة» (mirrors backup's note) + two scope groups «النهارده» / «الشهر ده» (reused ARB `dayToday` / `homeThisMonth`). Scope now visible without a new tone or icon. |
| P2-2 rhythm diverges from backup | export buttons now `min-height:48px` (was compact 36dp) + gap `s12`, matching the backup card's `.btn-el` directly above. Two injected cards read as one component. |
| P2-3 Wrap had no runSpacing | grid `gap: s12` sets an even row + column gap. Flutter handoff: regular buttons are **40dp visual inside a 48dp padded tap box** (`ButtonSize.regular` = 40, `custom_elevated_button.dart:11`), so the box already adds ~8dp between rows — set `spacing: AppSpacing.s12`, `runSpacing: AppSpacing.s4` (4 + 8 padding = 12 visual, matching the column gap). `runSpacing: s12` would re-introduce the uneven grid (~20 visual). |
| P2-4 blue spinner on grey | **deferred** (kit-level, outside family B's remit; backup-b has no busy state to set a precedent). Exporting state draws the current kit behaviour — disabled grey + the kit blue spinner — so the decision stage sees it. |

Keep (What works): tonal-success inks (`green050` fill, `grey950` label, `green700` icon), 48dp padded tap targets, the one-`BlocListener` gate that disables all five + spinners the pressed one, `SectionCard`/`SectionHeader`/`AppIcons.spreadsheet` composition, in-register nouns (المخزون/النواقص/العملاء/المبيعات/الأرباح — not reworded).

## UX copy (design:ux-copy)
- Card caption: «كل زر بيعمل ملف Excel ويفتح المشاركة» — says what the button does + what happens next (share sheet), plain Egyptian, matches backup's `backupNote` register. «Excel» bidi-isolated. **New ARB key — proposed `exportNote`**, mirroring `backupNote` (the only new string this surface adds).
- Group labels: «النهارده» (stock/shortages/customers snapshot today) · «الشهر ده» (sales/profits, current calendar month) — reused ARB verbatim (`dayToday` app_ar.arb:196, `homeThisMonth`:565; `exportTitle`:607 = «تصدير Excel»).

## Not addressed (for the decision stage)
- **P2-4** (blue spinner on grey) — deferred; drawn as current kit behaviour.
- **P2-5** (a11y) — each button still announces only its noun; no per-control `Semantics` hint added (card header carries context visually). Out of the conservative P1 remit.
- **P2-6** (text-scale) — handled with `maxLines:1` labels + the column reflow (3→2 at 1.3×, verified no clip); widest label «المخزون» fits.

## Flutter handoff
One `LayoutBuilder` computes the column count (1–3) from the widest measured label × `textScaler`, feeding **two** `Wrap`s (one per scope group) each with fixed-`each`-width children and `spacing/runSpacing: AppSpacing.s12`; same count both groups so columns align. Buttons keep `ButtonVariant.tonal` + `AppTone.success`, height unified to the backup card's regular size. Caption + the two `ex-label`s are `Text(TS.regular12 / TS.semi12, onSurfaceVariant)`. No period picker (spec D5). CSS emulates the fixed-width/left-packed Wrap with `grid repeat(auto-fill, minmax(6rem,1fr))` — reflows with text scale, orphan keeps column width.

## Iteration log

- **iter 1** — Plan above; cp template, built `ready` + `exporting` in the settings host frame (shop + prefs + backup context cards reused from settings-b/backup-b; export card is the focus). Added auto-scroll-to-bottom so the below-the-fold export card shows in the 844px frame. Renders clean, no PROBLEMS. Reviewed sheet + `--full` + 1.3× `--full`:
  - `ready`: caption + «النهارده» (3-up) / «الشهر ده» (2-up) groups; green tonal buttons, 48px, s12 gaps matching backup. Scope legible. P1 closed.
  - `exporting`: all five muted/disabled; «المبيعات» pressed shows the spinner. Gate reads clearly.
  - 1.3×: groups reflow 3→2 columns; the «العملاء» orphan keeps column width (right-packed), no clip, no overflow — the `minmax(6rem,1fr)` auto-fill behaves like the Flutter Wrap. Non-full frame confirms the card sits fully above the nav after scroll.
  - Stopped at iter 1: faithful, conservative, P1 + the two named P2s closed and visible; P2-4 deferred and documented.

## Variant C


Surface: the «تصدير Excel» export affordance, rendered inside the Settings family-C frame. Family C.
States: `ready`, `exporting` (exact ExportCubit keys). Skills invoked: `frontend-design:frontend-design`,
`design:ux-copy`. Light only.

## The bold bet (from the directions)

Family C collapses the hub's export weight. The 5-button block leaves the settings surface; the hub now
carries one **ExportIntentRow** («تصدير Excel») in the «بياناتك» group. Tapping it opens a
**ScopeExportSheet** — an `AppBottomSheet` where the five files are split under two `SectionHeader`s,
«النهارده» (today's snapshots) and «الشهر ده» (this month). Scope — invisible in the shipped card (audit
P1 #1) — becomes the sheet's spine.

Both required states live **inside the sheet**, so each `<section>` draws the sheet open over the dimmed
settings host.

## Plan (frontend-design pass 1)

Brand fixed: royal blue, Cairo, Lucide, light-only. This is Operate-mode chrome; boldness is the IA move
(row → sheet), not new colour. The settings-C host is copied verbatim (hero + 3 groups + nav + the export
intent row with its `e06e` forward chevron) so the surfaces read as one component column.

- **Color:** code tokens only. File buttons = `success.container` fill, `grey950` label, `green700` icon
  (the audit "What works" inks, ~16:1 / >3:1). Disabled = muted (grey200 fill, grey500 ink) — I own the
  disabled state, so no theme-default grey + blue spinner (audit P2 #4). Group headers `grey500`.
- **Type:** Cairo. Sheet title `bold18`; caption/subtitle `regular13`; group header `semi12`; button label
  `semi14`. Text in rem, everything else px.
- **Control = the button kit** (scope note: "Reuse SectionCard + button kit"). Full-width stacked
  tonal-success `CustomElevatedButton`s, one per file, `spreadsheet` leading glyph + label. Stacked (not a
  wrap grid) so each file reads as one clear tap row inside the sheet, and the caption's noun «زر» stays
  literally true. **Caption kept verbatim:** «كل زر بيعمل ملف Excel ويفتح المشاركة» (audit's named fix,
  rhymes with backup's `backupNote`).
- **Layout (ScopeExportSheet):**
  ```
  ▁▁ grip
  تصدير Excel                         title (bold18)
  كل زر بيعمل ملف Excel ويفتح المشاركة  subtitle/caption (regular13, grey500)
  ───────────────────────────────────
  النهارده                            SectionHeader (semi12)
  [▦ المخزون        ]                 tonal-success button, full width, ≥48px
  [▦ النواقص        ]
  [▦ العملاء        ]
  الشهر ده                            SectionHeader
  [▦ المبيعات       ]
  [▦ الأرباح        ]
  ```
- **ready:** all five enabled, success tint.
- **exporting:** one `BlocListener` gate — all five disabled; the pressed one («المبيعات») keeps its tint
  + label with a static `success`-ink spinner where the glyph was; the other four drop to **muted ink**
  (lower the colour, not the whole sheet's opacity). Sheet stays open and non-dismissible while busy.

## Implementation handoff (decides whether it is implementable as drawn)

The sheet creates a failure mode the inline card did not have: the `BlocListener` that builds + shares the
`.xlsx` after `done()` must survive the sheet being dismissed mid-export.
- Keep the `BlocListener` on the host `ExportIntentRow` — the settings route stays mounted under the modal
  scrim, so even if the owner drags the sheet closed mid-export the file still builds and shares. The
  listener's location, not a dismiss guard, solves it. Pass `ExportCubit` into the sheet with
  `BlocProvider.value`.
- (`showModalBottomSheet`'s `isDismissible`/`enableDrag` are read once at open — when the cubit is still
  `ready` — so they can't track `isBusy`; don't rely on them.) To also block back/scrim-dismiss while busy,
  wrap the sheet body in a `BlocBuilder` → `PopScope(canPop: !isBusy)`; this covers back + scrim, not drag,
  and is optional since the listener already makes a mid-export dismiss harmless.
- The sheet **stays open** through `inProgress → ready → done()` (all five disabled the whole time, per the
  shipped gate), then returns to `ready` (re-enabled). It does not auto-close; the owner may export more
  than one file, and closing is their tap. Logged here so the decision stage syncs it.
- **Kit delta for the two disabled styles (names the "implementable as drawn" claim):** in Flutter
  `isLoading` nulls `onPressed`, so a disabled `CustomElevatedButton` falls to the theme's default disabled
  grey + blue spinner (audit P2 #4). This variant draws two custom disabled styles instead: (a) the busy
  button keeps `tone.container` fill + `tone.onContainer` ink with a `tone.color` (green700) spinner;
  (b) the other four use a muted `outlineVariant` fill + `onSurfaceVariant` ink. Both are additive params on
  `CustomElevatedButton` (a loading/disabled background+foreground drawn from the tone), ~one line each.

## Copy (design:ux-copy)

- Sheet title: `exportTitle` «تصدير Excel» (verbatim ARB).
- Subtitle/caption (`ready`): «كل زر بيعمل ملف Excel ويفتح المشاركة» — the audit's approved line, active
  voice, says what each tap does (makes a file + opens share), addresses a11y P1 #5 at the group level. Kept
  verbatim so the control noun «زر» matches.
- Subtitle (`exporting`): «بنجهّز «المبيعات» وبنفتح المشاركة…» — a loading line that sets the wait
  expectation and names the file being built. **This is a new ARB key** with a `{kind}` placeholder (e.g.
  `exportBuilding` «بنجهّز «{kind}» وبنفتح المشاركة…»), listed in `problems_left`. Busy-button spinner carries
  `semanticsLabel`/`role=progressbar` «بنجهّز الملف» (preserves the shipped «What works» loading label).
- Group headers: `dayToday` «النهارده» / `homeThisMonth` «الشهر ده» (verbatim ARB — the audit's named scope
  fix). File labels verbatim: `exportStock` المخزون، `exportShortages` النواقص، `homeCustomers` العملاء،
  `navSales` المبيعات، `exportProfits` الأرباح.
- Host intent-row meta kept as settings-C has it («المخزون، النواقص، العملاء، المبيعات، الأرباح») — no
  divergence to sync. Verified real file contents in `lib/features/export/view/xlsx/export_sheets.dart`
  (stock = products+prices; shortages = +stock line; customers = every customer name/phone/owes/open; sales
  = month invoices; profits = daily/by-invoice/expenses sheets) — scope split is accurate; **no new ARB
  descriptor keys introduced** (per advisor: group headers already close the P1 scope cue).

## Review against the brief (frontend-design pass 2, anti-generic)

- Would I produce this for any settings card? No — the row→sheet move is specific to export's real
  today/month scope split, and the sheet exists to carry that split, not to decorate.
- Generated-design tells: no ALL-CAPS eyebrow (group labels are the app's own Arabic nouns), no 01/02
  numbering (5 files aren't a sequence), no middle-dot meta chain in the sheet, no gradient pills, no emoji,
  no `→` on buttons. One shadow level, tonal surfaces on the grey page, one AppRadii ladder.
- Boldness in one place: spent on the IA (row → scope sheet). Inside the sheet everything is the shipped
  kit (SectionHeader + tonal buttons), disciplined.
- Chanel's "remove one accessory": dropped per-file descriptor lines (would have been new ARB + visual
  noise; the group header already carries scope). Buttons stay label-only.
- Flutter cost: `AppBottomSheet` + `SectionHeader` + `CustomElevatedButton` (success tonal) + one
  `BlocProvider.value`; no new widget, no period picker (spec D5).

## Iteration log

- **iter 1** — Wrote plan + review above; `cp` template, built host (settings-C verbatim) + ScopeExportSheet
  for both states. Rendered `ready,exporting` + `ready` @1.3×; render.mjs reported no PROBLEMS. Read the
  sheet + 1.3× PNGs.
  - **Saw:** sheet opens over the dimmed hub; scope split («النهارده» / «الشهر ده») reads clearly (closes
    audit P1 #1); caption verbatim under the title (P1 fix + a11y P1 #5 at group level). `exporting`: four
    files muted-disabled, «المبيعات» keeps its green tint with a success-ink ring spinner (P2 #4, no blue
    spinner); progress subtitle «بنجهّز «المبيعات» وبنفتح المشاركة…» sets the wait expectation. 1.3× grows
    only text; full-width buttons + group headers survive, no clip/overflow, sheet still fits with the grip
    and all five files visible. Inks: label grey950 / icon green700 on green050 (~16:1 / >3:1), ≥48px taps.
  - **Changed:** nothing further needed — audit P1 + the named P2s (#4 tone spinner, #5 a11y caption, #6
    text-scale) are closed in one pass; «What works» inks, the one-gate disable, and the kit composition are
    preserved. Divergence logged: `exporting` subtitle swaps the invariant caption for a progress line
    (loading-state ux-copy); host intent-row meta unchanged from settings-C (no sync needed).
- **iter 2** — Tightened the implementability claims (review pass): (a) the busy button now carries the
  literal `disabled` attribute (state def = "all five disabled"), with `.fbtn.busy[disabled]` keeping the
  `success.container` tint so it stays visually active; (b) the spinner got `role="progressbar"` +
  `aria-label` «بنجهّز الملف» (keeps the shipped loading semantics); (c) corrected the dismissal handoff —
  the host-mounted `BlocListener` (not a dismiss guard) is what makes a mid-export dismiss safe, with
  `PopScope(canPop:!busy)` as the optional back/scrim block; (d) named the two custom disabled styles as the
  `CustomElevatedButton` delta; (e) logged the `exporting` subtitle as a new ARB key (`exportBuilding`,
  `{kind}`) in `problems_left`. Re-rendered `ready,exporting`; no PROBLEMS; `exporting` sheet unchanged
  visually (the `disabled` attr matched the already-muted styling), busy button still tinted with spinner.
  - **Stopped at 2 iterations** — design is unchanged since iter 1; the result meets the audit + rubric and
    the open items are named code deltas, not visual fixes.
