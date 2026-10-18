# restore-confirm-sheet — iterations

## Variant A


Dense/power-user family. Destructive confirm drawn over the dimmed **settings** host. Flow verified
(`backup_card.dart:100-116`): the copies sheet pops the chosen copy, then settings opens the confirm —
**one sheet over settings**, no stacked sheets. Required state: `populated` only — rendered as the
**pending:true** case, the data-loss case the audit's P0 is about; the host therefore shows the
**pending** backup state (info «في تغييرات لسه ما اتنسختش»), so frame and sheet agree.

## Plan → review-against-brief

**Thesis (family A):** dense, one-line footer; status-forward. The sheet is already compact; A's
differentiator is the **SwapOrderDangerFooter** (one-line, danger primary + «إلغاء» swapped to the
resting thumb) + a size-carrying subtitle.

**Tone decision (fixes audit P0 + P1 #3):** one tone, `danger`, end to end — header circle
(danger-container + danger-ink, triangle-alert), the pending callout, and the primary button. No
amber header, no blue primary. Restore is the app's only destructive confirm, so no sibling breaks.

**Footer (fixes P1 #4 / P0 #2):** two 50/50 buttons, one line. Swap-order param seats the safe
«إلغاء» at the **start (right, RTL)** = the resting thumb; the danger primary «رجّع النسخة»
(danger fill, white) sits at the end (left). The wipe is no longer the resting-thumb target, and it
no longer looks like an ordinary blue save.

**Pending line (fixes P0 #1 — not colour-only):** a line (per the invariant + family-A adaptation,
not a panel) — leading triangle-alert glyph (e193) in danger ink + SemiBold 0.8125rem danger-ink
text, no fill. Signalled by glyph + weight, not colour alone. Danger primary = `tone.solid`
(red600 fill) + white (`custom_elevated_button.dart:58-62`), ~4.8:1, AA.

**Copy (ux-copy + audit P2):**
- Title «ترجّع النسخة دي؟» (real ARB, Egyptian register — kept).
- Subtitle = the chosen copy's day+time «النهارده 2:14 م» (real ARB `backupDayTime`). Size dropped:
  it needs a new byte formatter and a middle-dot chain the brief bans; the pick already happened.
- Body «كل بيانات المحل اللي على الموبايل ده هتتمسح وتتبدّل ببيانات النسخة دي.» (real ARB — kept).
- Pending «في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.» (real ARB — kept).
- Primary → **«رجّع النسخة»** (proposed new ARB, replaces generic «استرجاع نسخة» to match the
  question's Egyptian verb «ترجّع» — audit P2). Secondary «إلغاء» (real ARB).

**Review vs generic tells:** no ALL-CAPS, no 01/02, no gradient, no emoji. Middle dot only as the
app's own meta separator (subtitle day·size), not decoration. One shadow (none — sheet is flat on
scrim). All colours via `--c-*`. Maps to `AppBottomSheet` + `SheetHeader(tone:danger)` +
`FormFooter(primaryTone:danger, swapOrder:true)` + `CalloutPanel(tone:danger)` — one new FormFooter
param (`swapOrder`), one new ARB string, no new kit.

## Iterations

- **i1** — Built host (dimmed settings, pending/info state) + confirm sheet. Rendered populated @1× and
  @1.3×. Saw: all P0/P1 closed — one danger tone (header circle danger-container, pending glyph+SemiBold,
  danger-fill primary); swap-order one-line footer seats «إلغاء» at the right (resting thumb, RTL) and
  «رجّع النسخة» (danger) at the left; frame info-pill + card status agree with the pending sheet. @1.3×
  the footer stays one line, both buttons fit, the warning wraps to 2 lines with no overflow/clip
  (render exits clean). RTL + bdi (time/phone/Latin) correct, Latin digits, no currency. No defects to
  fix — stopped at 1 iteration.
- **host fixes (same iter)** — verified the real `BackupStatusChip` (`backup_status_chip.dart`) has **no**
  pending variant: it is a solid blue700 pill showing `backupPill` «آخر نسخة {when}». Corrected the app-bar
  chip to that (was an invented info pill); the pending signal stays on the card status line only
  («في تغييرات لسه ما اتنسختش» info) where the directions put it. Split the card's «آخر نسخة: …» onto its
  own `bk-when`-style line (dropped the rule-11 dot chain). Re-rendered; PNGs match the file.

**pending:false** (the other real variant, not rendered): identical sheet **without** the warning line;
danger tone kept (group decision — restore is reversible then but stays the only destructive confirm).
That answers audit P1 #5: the two states are no longer flat/identical — the data-loss state carries the
glyph+SemiBold danger line the reversible one omits.

## Variant B


Conservative family. Keep the `AppBottomSheet` shape the shop already knows; fix only the audit's
P0/P1 inside existing kit params. `backup_card.dart:100-114` confirms `showBackupCopiesSheet` is
awaited and closed **before** `showRestoreConfirmSheet` opens, so the real host is the dimmed
**settings** screen with one sheet on it (settings host CSS lifted verbatim from backup-copies-sheet
variant-b, for group continuity). Required state: `populated` only — rendered as the **pending:true**
case (the data-loss case the P0 is about; it exercises every element).

## Plan → review-against-brief

**Thesis (family B):** lowest blast radius, highest recognisability. No new layout, no new surface —
the same drag-handle → header → body → footer sheet, with the three audit fixes made through params
the kit already has or a one-line extension.

**Tone decision (fixes P0 + P1 #3):** one tone, `danger`, end to end. Header circle = danger-container
fill + danger-ink triangle-alert (&#xe193;), replacing today's amber. Restore is the app's **only**
destructive confirm, so no sibling pattern breaks (audit + widgets.md tone table has no row for a
destructive confirm → pick `danger` for an irreversible wipe).

**Footer — StackedDangerFooter (fixes P0 #2 + P1 #4 + the 1.3× wrap risk):** `FormFooter` stacks
instead of the 50/50 row. Danger primary «استرجاع» (danger fill, white, full-width, xl) on **top**;
«إلغاء» ghost full-width **beneath**, nearest the thumb. The wipe no longer looks like an ordinary
blue save, and the safe default — not the destructive action — is the resting-thumb target. Full-width
stacking also removes the ~165px half-button that the audit flags for ellipsis at bold15 × 1.3.

**Pending line (fixes P0 #1 — not colour-only):** stays a bare line (no panel — that is variant A's
move and would blur A/B), but now an icon + text row: leading triangle-alert glyph (&#xe193;, ~16px,
danger-ink) + **SemiBold** danger-ink text. Signalled by glyph + weight, not colour alone
(WCAG 1.4.1). Exactly the "warning glyph + SemiBold" the audit P0 #1, the directions invariant and the
task B-adaptation line all ask for.

**Copy (ux-copy + audit P2):**
- Title «ترجّع النسخة دي؟» (real ARB — kept).
- Subtitle = the chosen copy's day+time «امبارح 8:15 م» (real `backupWhen`, bidi-isolated). No size:
  the B column doesn't ask for it, a day · size chain is the middle-dot tell (brief rule 11), and the
  user already picked the copy one sheet back (audit P2 = minor).
- Body «كل بيانات المحل اللي على الموبايل ده هتتمسح وتتبدّل ببيانات النسخة دي.» (real ARB — kept).
- Pending «في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.» (real ARB — kept).
- Primary → «استرجاع» — a **new ARB key** (not in `app_ar.arb`; only `backupRestore` «استرجاع نسخة»
  exists), shared with copies-sheet B's per-row button. Chosen over «استرجاع نسخة» per the scope note
  and to match the title's رجع root; the stacked full-width button already removes the wrap risk, so
  the shortening is about voice, not width. Secondary «إلغاء» (real ARB).

**Review vs generic tells:** no ALL-CAPS eyebrow, no 01/02, no gradient pill, no emoji, one shadow
(none — the sheet is flat on the scrim). Middle dot only as the app's own meta separator in the
subtitle (day · size), not decoration. All colours via `--c-*`. Text in rem, everything else px.
Maps to `AppBottomSheet` + `SheetHeader(tone: danger)` + a plain icon+SemiBold danger row +
`FormFooter(primaryTone: danger, stacked: true)` — one new FormFooter param (`stacked`), the
`primaryTone` already decided in products' §4, and one new ARB key «استرجاع» shared with copies-sheet
B. No new kit.

**Where B differs from A/C:** A = one-line swap-order footer (dense); C = DecisionFactHero (bold
rethink, consequence demoted). B = the same sheet, stacked footer, «إلغاء» at the thumb — the "ship
it" fix.

## Iterations

- **i1 (1× + 1.3×):** Built the settings host (verbatim from backup-copies-sheet variant-b) + scrim
  (.45) + the confirm sheet. Rendered both scales clean — no PROBLEMS, Cairo loaded. Review vs audit:
  one danger tone end to end (header circle danger-container/ink triangle-alert, pending line, primary
  fill) — closes P0 + P1 #3; stacked footer with the danger «استرجاع» on top and «إلغاء» full-width at
  the thumb — closes P0 #2 + P1 #4; pending line is glyph + SemiBold, not colour-only — closes P0 #1.
  At 1.3× the pending line wraps to 2 lines and both full-width buttons hold (no ellipsis, no wrap) —
  the half-button risk the audit flagged is gone. RTL correct (header icon at the end, host chevron
  points right, phone/date bidi-isolated, Latin digits). Contrast: white on `--c-danger-solid` ≈ 4.8:1,
  red text `--c-danger-ink` on white 6.9:1 — both pass.
- **i2 (1.3×):** Kit-match tidy — `.sheet-head` → `align-items: center` (SheetHeader's Row centers;
  B makes no SheetHeader change) and `.sheet-body` gap → `--s8` (the real Column's `spacing: s8`).
  Added the host backup card's mid-restore busy state (disabled «نسخ دلوقتي» + spinner on the restore
  button) for continuity with copies-sheet B — the cubit is still `restoring` while the confirm is
  open (backup_card.dart:115-119). Re-rendered 1.3× clean; header icon now centers against the
  title+subtitle block, pending line wraps to 2 lines, footer holds. Done.

## Rubric (1–5)

| axis | score | note |
|---|---|---|
| hierarchy & scannability | 5 | title → consequence → danger pending line → stacked actions; danger primary is the loudest mark |
| brand consistency | 5 | one danger tone, Cairo, all `--c-*`, no new colour |
| RTL correctness | 5 | header icon at end, host chevron points right, phone/date bidi-isolated, Latin digits |
| accessibility | 5 | targets ≥48px, glyph+weight not colour-only, both inks AA on their grounds |
| density fit | 4 | conservative sheet; stacked footer is taller than a row but reads safer for a wipe |
| Flutter cost | 5 | `FormFooter(primaryTone, stacked)` + one ARB key; no new kit |
| perf risk | 5 | no blur/shadow/gradient/animation; flat on scrim |

## Variant C


Family C = jobs-first, data-safety leads. This sheet is the app's **only** destructive confirm, so
safety is the whole job. Skills: frontend-design:frontend-design, design:ux-copy.

## Host resolved (code, not guess)
`backup_card.dart:100-114` — `showBackupCopiesSheet` is **awaited and pops** (returns the chosen
`BackupCopy`) *before* `showRestoreConfirmSheet` opens. So the copies sheet is gone; the host behind
the scrim is the **settings hub** (family-C restyle: DataSafetyHero + intent groups), dimmed. Not a
stacked copies sheet.

## Plan (frontend-design pass 1)
Brand is fixed (Cairo, blue, light-only, tokens). The "design" freedom here is **IA + tone + order**,
per the brief — so the plan is a hierarchy plan, not a palette plan.

- **Tone:** one tone, `danger`, for an irreversible wipe (audit P1 #3 — kills the three-tone muddle:
  no amber header + red line + blue button). Header glyph = `restore` (e148) in danger tint, so the
  pending callout keeps `triangle-alert` (e193) as the sole red-triangle data-loss signal (advisor #4).
- **DecisionFactHero (the one bold block, family C's real difference from B):** opens with the
  decision fact — which copy restores — as a bold line «آخر نسخة: {when}», `{when}` bidi-isolated,
  size on a quiet outline badge beneath (no middle-dot chain). Borrows debts `TotalHeroHeader`
  composition (label small, fact loud). The consequence «…هتتمسح وتتبدّل…» is demoted to body grey
  under it.
- **pending:true callout:** `danger-container` panel, `triangle-alert` glyph + SemiBold danger ink +
  the real line «في تغييرات على الموبايل ده لسه ما اتنسختش وهتضيع.» — not colour-only (audit P0 #1).
- **SafeDefaultFooter (stacked):** danger destructive button on **top**, «إلغاء» full-width **beneath**
  = nearest the thumb, the resting/default target (audit P1 #4, P0 #2). «إلغاء» is a quiet *tonal*
  secondary so two filled buttons don't fight at the thumb (advisor #8). Stacking also clears the
  1.3× side-by-side wrap risk the audit flags in P2.

### Wireframe
```
[dimmed settings hub]           ← scrim, opacity .45, --c-on-surface
──────────────── sheet (card, r14, top) ────────────────
       ▁▁▁  drag handle
  (○ restore, danger tint)   ترجّع النسخة دي؟            ← SheetHeader, danger
  ┌──────────── DecisionFactHero ────────────┐
  │ آخر نسخة:  امبارح 9:12 م      (bold, loud) │
  │ [ 2.4 ميجا ] outline badge    (quiet)      │
  └───────────────────────────────────────────┘
  كل بيانات المحل اللي على الموبايل ده هتتمسح …   ← consequence, body grey
  ┌ danger-container ────────────────────────┐
  │ ⚠ في تغييرات لسه ما اتنسختش وهتضيع.  (SB) │   ← pending callout
  └───────────────────────────────────────────┘
  [   رجّع النسخة   ]  danger fill, full-width   ← destructive, top
  [      إلغاء      ]  tonal, full-width         ← safe default, at thumb
```

## Review against brief (pass 2 — kill the defaults)
- No cream/serif/terracotta, no ALL-CAPS eyebrow, no `01/02`, no middle-dot chain, no emoji, no
  gradient/blur/clip-path. Scrim is a flat tinted element (no `rgba()` literal, one shadow level).
- Hero is **not** the generic "big number + gradient" — it is a date fact (the thing the owner must
  verify before a wipe), loud because it is the decision, borrowing an existing kit composition.
- Would I produce this for any confirm sheet? No: a generic confirm centres the title + two side-by-
  side buttons. This leads with the *restored copy's date* and seats the safe button under the thumb —
  both are jobs-first choices specific to "which copy am I about to overwrite everything with?".
- Copy (ux-copy): CTA names the outcome in the sheet's Egyptian voice — «رجّع النسخة» (matches the
  title's «ترجّع»), not the MSA card label «استرجاع نسخة». Consequence stated plainly, already in ARB.

## Caveats / proposals logged
- **«آخر نسخة: {when}» can lie** if the owner picked an *older* copy (the copies sheet lists 3). I
  depict the **newest** copy so the label is true. Proposed: when the pick isn't the newest, drop
  «آخر» and show `backupWhen` alone (the code's current subtitle string) — a one-string branch.
- **New ARB** `restoreConfirmAction` «رجّع النسخة» (do **not** rename `backupRestore`; the backup-card
  invariant keeps «استرجاع نسخة»).
- **New ARB / shared with copies-sheet** `backupSizeMega` «{n} ميجا» for the size badge.
- **Kit change** `FormFooter(stacked: true, primaryTone: AppTone.danger)` — both buttons full-width,
  48px; secondary rendered tonal. Same stacked footer family B also adopts; C adds the hero + glyph.
- **pending:false** (not rendered; only `populated` required): same sheet, **no** danger-container
  callout — danger stays on the hero header + the destructive button only; the restore is reversible
  (phone already holds the newest Drive copy), so it reads calmer by one removed block (audit P1 #5).

## Iterations
- **i1 — build + render (1× & 1.3×):** sheet reads as planned — danger header icon, DecisionFactHero
  bold date + size badge, demoted consequence, danger-container callout (glyph + SemiBold), stacked
  SafeDefaultFooter (red top, «إلغاء» at thumb). No overflow/clip at either scale; callout wraps to 2
  lines cleanly; both buttons full-width ≥48px survive 1.3×. **Caught a consistency bug:** the dimmed
  host hero said «بياناتك محفوظة · النهارده 2:40 م» (newest=today) while the sheet restored an older
  «امبارح 9:12 م» — the «آخر نسخة» label would be false and the host wrongly read "safe" for a
  pending:true scene.
- **i2 — host → pending state:** host DataSafetyHero now info-tone «في تغييرات لسه ما اتنسختش» +
  «آخر نسخة: امبارح 9:12 م» (cloud-upload glyph). The sheet restores that same newest copy, so the
  hero's «آخر نسخة» is now true and the whole narrative is coherent (last backup yesterday → unsynced
  changes today → restoring yesterday's copy loses today's). Re-rendered 1× & 1.3×: clean.
- **i3 — hard-rule cleanup:** dropped the sheet's `rgba()` box-shadow (rule 3; a modal over a scrim
  needs none). «إلغاء» `.btn-safe` was grey050-fill + grey200 border on white (~1.2:1, failed the 3:1
  boundary rule) → now an **outlined** button `--c-card` + `--c-outline` (grey400), so the resting
  target reads as a button. `.btn` 50→48px (= `ButtonSize.xl`); `.hero-size` padding and the callout
  1px nudged onto the AppSpacing scale. Confirmed `app_bottom_sheet.dart:182 useRootNavigator:true` →
  the sheet covers the NavigationBar, so no nav bar is drawn under the scrim (host is correct).
  Re-rendered 1× & 1.3×: clean, done in 3. Screen CSS carries no raw hex/`rgba` (only template chrome
  does); no `--p-*` token used.

## Audit fixes landed
- **P0 #1** (data-loss line colour-only): now a `danger-container` callout with `triangle-alert` glyph
  + SemiBold ink. **P0 #2** (destructive == save affordance): primary is danger-fill + under a demoted,
  not resting, position. **P1 #3** (three tones): one tone, danger, throughout (header icon reserved
  `restore` so triangle-alert is the lone red-triangle). **P1 #4** (destructive under the thumb):
  stacked footer seats safe «إلغاء» at the thumb. **P1 #5** (states look identical): logged pending:false
  branch (no callout). **P2** register: CTA «رجّع النسخة». Kept "What works": plain-Egyptian
  consequence copy, pending-scoped warning, white sheet contrast, kit end-to-end.
</content>
</invoke>
