# Iterations — backup / found-copies-sheet

## Variant A

# iter-a — backup/found-copies-sheet, variant A «لوحة واحدة»

Skills: frontend-design:frontend-design, design:ux-copy.

## Plan (tokens are fixed by brief — brand, light-only; design = IA + interaction)

- **Surface:** `showModalBottomSheet` (`AppBottomSheet`) over a **dimmed Family-A settings** host
  (reuse settings/settings variant-a markup, scrim + handle like products/stop-product-sheet).
- **Header:** `AppTone.info` — backup glyph (&#xe088;) on blue100 circle, title «في نسخ على الحساب ده».
  Info stays on the *header* (the discovery is informational); the *danger* rides the overwrite action.
- **Body (the one real fix — decision fact leads):**
  1. «آخر نسخة» bold `onSurface` line with the date, `{when}` isolated in `<bdi>`; a quiet size meta
     «2.4 ميجا» reassures which copy (BackupCopy.size exists).
  2. one plain grey line inviting the safe path (restore onto this phone).
  3. a **danger-ink consequence line** for the overwrite path — triangle-alert glyph (&#xe193;) +
     SemiBold, so it is not colour-only (matches the sibling restore-confirm escalation; P1-1/#2).
- **Footer (SwapOrder/asymmetric, Family-A one line):** primary «استرجاع نسخة» **default filled blue,
  wide** (safe, loses nothing on a fresh install → stays default per directions). Secondary
  «نسخ الموبايل ده» **danger-text, intrinsic width** (sales §5 `secondaryTone` + intrinsic secondary) —
  the risky overwrite is visibly the smaller, red-inked choice. No `primaryTone: danger` here.

## Review against brief (kill the generic defaults)

- No eyebrow caps, no `01/02`, no middle-dot decoration, no gradient pills, no emoji — checked.
- Not the SaaS-card kit: one sheet, one shadow (scrim only), kit radii.
- Asymmetry is the idea: wide safe primary vs small danger-text secondary — spends boldness in one place
  (the footer), everything else quiet. This is a *choice* for a destructive-adjacent confirm, not a default.
- Copy (ux-copy): button names the action, consequence names the effect. «نسخ الموبايل ده» kept one line
  per directions; effect moved to the body line «النسخة الجديدة هتحل محل القديمة» (audit UX fix: clearer
  referent than «نسخه هتاخد مكان القديمة»). Register Egyptian, matches «آخر نسخة»، «استرجاع».

## Audit P0/P1 coverage

- P1-4 decision fact lifted bold + `{when}` isolated — body §1.
- P1-1/P1-2 overwrite danger framing + sibling escalation — danger line (glyph+SemiBold) + danger-text secondary.
- P1-3 asymmetric weight — wide default primary vs intrinsic danger-text secondary.
- P2-8 bidi — `{when}` and size in `<bdi>`.
- P2-5 year — out of this populated state (relative «امبارح»); noted for decision.

## States: populated only (inventory).

## Advisor corrections applied (before coding)
- Host is the **unlinked/fresh-install** settings, not linked settings-A: app-bar chip neutral
  «لسه ما اتعملتش نسخة», backup card status «لسه ما اتعملتش نسخة» + «اربط Google Drive» button, shop row
  = seeded name only (no phone/address). Behind the sheet it no longer contradicts «في نسخ على الحساب ده».
- Added a 48px close **X** (`showClose`) as the real escape — barrier-only dismiss (P2-9) + a red
  secondary in the "skip" slot was an overwrite-by-mistake hazard; X gives a non-destructive out.
- Consequence copy avoids implying an empty phone or instant wipe: «النسخة الجديدة هتحل محل أقدم نسخة على
  الحساب» (keptCopies=3 prunes the oldest; not immediate erasure). Lead line now says restore lets you
  **pick** the copy next (fixes P2-6; it is why the default-blue primary is safe — the wipe is guarded by
  restore-confirm downstream). Danger line sits directly above the footer so red means one thing.
- Namespaced every sheet class `.sh-*`; deleted empty/loading/error sections (populated only).

## Scope-note rejection (log for decision stage)
Rejected the task's scope-note copy («لقينا نسخة احتياطية» / «استرجاع آخر نسخة» / «ابدأ من جديد») in
favour of the real ARB («في نسخ على الحساب ده» / «استرجاع نسخة» / «نسخ الموبايل ده»), per the audit's
UX-copy finding — the scope note is script text, not shipped strings.

## Log
- (iter 1) Rendered populated 1× + 1.3×, both clean (no PROBLEMS). Sheet over dimmed unlinked settings:
  info header, bold «آخر نسخة: امبارح 2:14 م» + size «2.4 ميجا», reassuring restore lead, danger warning
  box (triangle glyph + SemiBold danger ink) directly above the footer, wide default-blue «استرجاع نسخة»
  + intrinsic red-text «نسخ الموبايل ده» + close X. At 1.3× the secondary stays one line and the primary
  doesn't ellipsize; warning/lead wrap gracefully; no overflow. All P1 (1–4) + P2-6/8 closed. Stopping at 1 iteration.

## Variant B

# iter-b — backup/found-copies-sheet (variant B, «نفس الشكل، مظبوط»)

## Plan (frontend-design: plan → review-against-brief)

Surface: `showFoundCopiesSheet` → `AppBottomSheet` (SheetDragHandle + SheetHeader) over a **dimmed
settings** host. Fresh install found copies on Drive. One required state: `populated`.

Family B = conservative: keep the kit sheet shape, fix the audit's P1s inside existing kit params.

### Tokens (fixed brand — no choices to make)
Cairo, Lucide, light-only, blue600/700, info header = blue container + blue700 ink. No currency on
this sheet.

### Layout (ASCII)
```
┌──────────────────────────── scrim (dimmed settings) ──┐
│                                                         │
│  ┌─────────────── sheet (14px top radius) ──────────┐  │
│  │              ▁▁▁ drag handle                      │  │
│  │  (🛢 info)  في نسخ على الحساب ده                   │  │ header: backup icon on blue container
│  │                                                   │  │
│  │  آخر نسخة: امبارح 9:30 م            ← bold hero    │  │ P1-4 decision fact lifted, {when} bdi
│  │  ⚠ لو نسخت الموبايل ده، النسخة اللي                 │  │ P1-1/2 consequence in danger-ink + glyph
│  │     هتتعمل هتحل محل القديمة.                         │  │  (escalation on the overwrite, not header)
│  │                                                   │  │
│  │       انسخ الموبايل ده بدل القديمة  ← danger text  │  │ danger on TOP (not under the thumb)
│  │  [      استرجاع نسخة  ⟲      ]   ← filled, thumb   │  │ safe primary = recommended, at the thumb
│  └───────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────┘
```
Content start-aligned (RTL). Footer: **stacked at every scale** (family-B StackedDangerFooter; clears
P2-7 wrap outright). **Stacked order = danger on top**: the danger-text secondary «انسخ الموبايل ده بدل
القديمة» rides above, the filled safe primary «استرجاع نسخة» is full-width at the bottom nearest the
resting thumb — here the safe button is also the recommended fresh-install action, so safety and
recommendation agree. Primary stays default (NOT `primaryTone:danger`), per the found-copies invariant.

### Audit fixes mapped
- **P1-1 / P1-2** overwrite gets no danger framing / sibling-inconsistent → escalate on the **secondary
  button** (danger tone) + a **danger-ink consequence line with a triangle-alert glyph** (not colour-only).
  Header stays `info` — the frame is informational («لقينا نسخك»), the danger is localized to the one
  risky choice, per the found-copies invariant (do not flip the whole header to danger here).
- **P1-3** 50/50 hides the safe button → filled wide primary vs narrow danger-**text** secondary. The
  recessive text button reads as "the other option," not a co-equal.
- **P1-4** decision fact buried → «آخر نسخة: {when}» promoted to a bold `onSurface` line; consequence demoted.
- **P2-7** 1.3× wrap → footer stacked at every scale (no half-buttons to wrap); verified in the 1.3× render.
- **P2-8** bidi → `{when}` wrapped in `<bdi>`.
- **P2-9** (optional, non-blocking) → `showClose:true` adds a close X in the SheetHeader so a first-install
  shopkeeper has an explicit back-out (existing kit param, stays inside family B).
- **ux-copy** noun/verb «نسخ» → imperative **«انسخ الموبايل ده بدل القديمة»** (names the effect, per the
  invariant; stacked full-width row has the room). The consequence line uses the audit's wording
  «النسخة اللي هتتعمل هتحل محل القديمة» so «اللي هتتعمل» can't be misread as the found copy.
  **ARB changes (real, not a reword of the same string):**
  - `backupFoundBody` retired. Replaced by **two** new strings, two `Text` widgets:
    - bold line «آخر نسخة: {when}», `{when}` isolated (`AppFormat.isolate`/`<bdi>`);
    - consequence «لو نسخت الموبايل ده، النسخة اللي هتتعمل هتحل محل القديمة.» (was «…نسخه هتاخد مكان القديمة.»).
  - `backupThisPhone` «نسخ الموبايل ده» → «انسخ الموبايل ده بدل القديمة».

### Left open (outside family-B P0/P1 scope — carry to decision)
- **P2-5** `when` still shows no year (`relativeDay` → `dayMonth`); a copy from last year reads «15 سبتمبر».
- **P2-6** title «في نسخ…» (plural) vs body showing only the newest copy, and «استرجاع نسخة» opening a
  chooser the body never hints at. Left for a copy/flow pass, not a kit fix.
- **Kit decision this variant forces:** `FormFooter` stacked mode must order by **tone, not slot** — danger
  on top, safe button at the thumb. Here the *secondary* is on top; on restore-confirm B the *primary* is on
  top. Same rule, so stacked `FormFooter` needs an explicit order param (or tone-derived order), else merge
  loses it.
- **Noticed, non-blocking:** the red consequence line sits directly above the red borderless danger-text
  secondary — two red elements. The text-danger secondary is sales §5's chosen form and a 48px centered
  target, so it reads as a button by Material `TextButton` convention, but a reviewer could read it as a
  second warning line. Flag for the decision stage.

### Host (dimmed settings, fresh install)
Unlinked backup card «اربط Google Drive» (from backup-card/variant-b), shop row name-only
«محل الجنزوري للزيوت» (null phone/address on a fresh DB), threshold 3. Scrim = `--c-on-surface` @ .4 opacity,
no extra sheet shadow.

### Review against brief (generic-default check)
- Not a SaaS-card kit dump: it's the app's real sheet archetype, one shadow (the sheet lift), tonal
  surfaces, no gradients/blur. OK.
- No ALL-CAPS eyebrow, no 01/02 numbering, no middle-dot chains, no emoji. OK.
- The one bold move = the danger-ink consequence line + recessive danger-text secondary; everything
  else stays quiet. Matches "spend boldness in one place." OK.
- Flutter-mappable: `AppBottomSheet` + `FormFooter` (secondaryTone danger, sales §5) + two `Text`s. OK.

## Iterations

- **iter 1** — Built host (dimmed unlinked settings) + scrim + sheet. Rendered populated @1× and @1.3×.
  Saw: stacked footer holds at both scales — danger-text secondary on top, filled «استرجاع نسخة» full-width
  at the thumb, no wrap; «آخر نسخة» bold hero reads first; danger-ink consequence line with ⚠ glyph carries
  the overwrite risk; header stays info. Clean, no PROBLEMS. One defect: close-X tap target was 40×40 (<48).
- **iter 2** — Bumped `.sheet-close` to 48×48 (negative margin keeps the optical inset). Re-rendered @1×:
  layout unchanged, target now passes 2.5.5. All P1s + P2-7/8/9 and the ux-copy points closed within
  family-B kit params; P2-5/P2-6 left open on purpose (see above). Stopped at 2 iterations (nothing left
  failing the audit/rubric within scope).

## Variant C

# iter-c — backup/found-copies-sheet · family C «الأمان الأول» (jobs-first)

## Plan (frontend-design: plan → review-against-brief → build → critique)

**Subject/job.** A fresh-install moment: the unlinked phone tapped «نسخ دلوقتي», Drive already holds
copies. The owner's job = decide "is the copy worth getting back, or do I start this phone fresh?"
The decision pivots on ONE fact — when the last copy was made. Family C leads every sheet with that
fact.

**Tokens** — fixed brand, no new ones. info tone (`AppTone.info`) is the sheet's identity (header
circle `--c-primary-container`/`--c-primary-ink`). Danger ink only on the destructive verb. Page grey
`#F5F7FA`; cards white + `--c-outline-variant`.

**Family-C component vocabulary used here:**
- **DecisionFactHero** — the body opens with a tonal info block: «آخر نسخة» label + the `{when}` bold
  and large (isolated `<bdi>`) + size `2.4 ميجا`. The decision fact is the hero, not a mid-sentence
  grey clause. Consequence demoted to a plain line beneath, and the overwrite warning sits in a
  danger-tinted line (names the effect).
- **SafeDefaultFooter** — STACKED (not side-by-side): destructive «نسخ الموبايل ده» on top in danger
  ink (ghost, full-width), safe «استرجاع نسخة» primary filled on the bottom = the resting-thumb
  target. Fresh install loses nothing by restoring, so primary stays default blue (NOT danger).
- Host behind the dimmed scrim = C-family settings: DataSafetyHero (backup, unlinked →
  «اربط Google Drive») + three `SectionHeader` intent groups (بياناتك / محلك / تفضيلات), ExportIntentRow.

**Layout (ASCII, sheet over dimmed settings):**
```
[ app bar: الإعدادات ]
[ بياناتك ───────────── ]   ← SectionHeader (dimmed)
[  DataSafetyHero: اربط Google Drive ]
[  تصدير Excel            > ]
... scrim ...
┌ sheet ───────────────────┐
│  ⟳ backup   في نسخ…    ✕ │
│ ┌ info hero ───────────┐ │
│ │ آخر نسخة              │ │
│ │ امبارح 2:14 م  2.4 ميجا│ │   ← bold, large, isolated
│ └──────────────────────┘ │
│ ترجّعها… كل بياناتك ترجع │   ← consequence demoted
│ ⚠ لو نسخت الموبايل ده…   │   ← overwrite names effect
│ ┌──────────────────────┐ │
│ │  نسخ الموبايل ده (danger)│  ← destructive on top
│ ├──────────────────────┤ │
│ │  ⟳ استرجاع نسخة (blue) │ │  ← safe, resting thumb
│ └──────────────────────┘ │
└──────────────────────────┘
```

## Review against the brief (anti-generic pass)
- No ALL-CAPS eyebrow, no 01/02 numbering, no middle-dot meta chain (DataSafetyHero splits status and
  «آخر نسخة» onto two lines per directions), no gradient/emoji. ✔
- Risk: a tinted "hero card" inside a sheet could read as the SaaS-card default. Mitigation: ONE
  tinted block only, flat (no shadow), carrying the single decision fact — it earns its weight.
- Distinct from A: A = baseline fact row + horizontal footer (wide primary + intrinsic danger text).
  C = tonal DecisionFactHero block + STACKED footer (danger on top, safe at thumb). Real IA/interaction
  difference, same brand.
- Copy (design:ux-copy): confirmation names the action + consequence; destructive verb names the
  effect «نسخ الموبايل ده (هيحل محل القديمة)»; safe primary keeps shipped «استرجاع نسخة». Register
  matches app Egyptian voice.

## Iterations
- **iter 1** — built host (unlinked DataSafetyHero + 3 intent groups) + sheet. Rendered populated at
  1× and 1.3× (skipped `--full`: a sheet, not a long screen — `--full` breaks the absolute scrim).
  Saw: clean exit, no PROBLEMS. DecisionFactHero (info tint, «آخر نسخة» + bold 1.375rem isolated
  «امبارح 2:14 م» + «2.4 ميجا» pill) reads as the hero; consequence demoted; danger callout sits
  directly above the destructive button; stacked footer reads correctly — danger-ghost «نسخ الموبايل
  ده بدل القديمة» on top, blue filled «استرجاع نسخة» at the thumb. At 1.3× the whole sheet fits the
  788px area, neither button wraps, title wraps «ده» to a 2nd line (acceptable). Audit P1-1..4 + P2-6..9
  all closed.
- **iter 2** — review fixes: (a) close X 44→48px (hard target rule); (b) **aligned DecisionFactHero to
  the sibling restore-confirm-c** — outlined container, one bold 1.125rem line «آخر نسخة: {when}»,
  outlined size pill (dropped the blue-tint + small-label-over-big-value split, which was also the
  "big number" default); the info identity stays in the header circle only; (c) destructive button
  border red200→`--c-danger-solid` (3:1 boundary); (d) button copy «بدل الأقدم» now names the same
  effect as the callout «أقدم نسخة». Re-rendered 1× + 1.3×: clean, no wrap/overflow, hero + footer
  consistent with the sibling. Shipped iter 2.

## Footer-API reconciliation (both backup confirm sheets)
- restore-confirm-c maps `FormFooter(stacked: true, primaryTone: danger)` (danger = its primary).
- found-copies-c maps `FormFooter(stacked: true, secondaryTone: danger)` (danger = its secondary;
  directions forbid `primaryTone: danger` here — a fresh install loses nothing by restoring).
- **Shared rule the `stacked` param must honour:** the danger-toned button sits on **top**, whichever
  slot it occupies; the safe/default button is the resting-thumb target at the bottom.

## Flutter mapping (for the decision stage)
- **DecisionFactHero** → an outlined `Container` (`--c-outline-variant`, `AppRadii.card`) holding a
  `Column`: one bold `TS.bold18` line «آخر نسخة: {when}» (`{when}` isolated) + an outlined size pill.
  **Identical shape to restore-confirm-sheet-c** — one shared component; the header circle carries the
  per-sheet tone (info here, danger there), not the hero.
- **SafeDefaultFooter** → `FormFooter(stacked: true, secondaryTone: AppTone.danger)`; `stacked` seats
  the danger-toned button on top and the default primary at the thumb (NO `primaryTone`). See the
  footer-API reconciliation above.
- **New bits flagged:**
  - A byte formatter + ARB for «ميجا» (no code formatter today; `BackupCopy.size` exists).
  - `FormFooter.stacked` param (tone-driven order — shared with restore-confirm-c).
  - `backupFoundBody` rewritten (title «في نسخ على الحساب ده» kept): fact split from consequence, the
    restore line names the chooser step, the overwrite callout + verb name the effect «أقدم نسخة».
  - Two new `AppIcons`: `database` (`e0ad`, size pill) and `cloud-upload` (`e091`, destructive verb).
- P2-5 (year in `{when}`): `relativeDay` falls back to day-month without a year; show the year once the
  date isn't the current calendar year — a `backup_text`/`relative_day` fix, not a layout one.
