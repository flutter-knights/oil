# Iterations — backup/backup-copies-sheet

## Variant A


Skills: frontend-design:frontend-design, design:ux-copy (+ audit skills already run).

## Plan → review-against-brief (before coding)

**Subject:** a modal sheet over dimmed settings that lists the ≤3 Google Drive copies to restore from.
Operate mode: scannability + a visible verb per row. Brand fixed (blue600/700, Cairo, light-only).

**Token system (all from `tokens.md`, no new `--p-*`):**
- Colour: sheet = `--c-card` white; scrim = `--c-on-surface` @ .5; header circle = `--c-primary-container`
  + `--c-primary-ink` glyph (info tone, audit #4); «استرجاع» text = `--c-primary-ink`; dividers
  `--c-outline-variant`. Empty snackbar = info (`--c-primary-container` / `--c-primary-ink`), never red.
- Type: row «when» `TS.semi15`-ish (0.9375rem/600) hero; size subtitle 0.8125rem/400 onSurfaceVariant;
  «استرجاع» 0.875rem/600 primary-ink.
- Layout: reuse stop-sheet scrim/sheet/handle + settings-A host behind. Rows = `DividedList` of
  `AppListTile(title, subtitle, trailing: «استرجاع», showChevron:false)`.

**Review vs brief / generic tells:** no eyebrows, no 01/02 numbering, no middle-dot chains (size on its
own subtitle line, not «time · size»). One shadow (none — tonal). TrailingActionRow is the single bold
move; everything else is quiet kit. Bold spent in one place (the per-row verb). ✅

## Resolved conflicts (logged)
- **Drop «نسخة جديدة».** Scope note names it, but audit #6 + directions invariant + task Adaptation all say
  restore-only. No new-backup primary in the sheet (the card owns «نسخ دلوقتي»).
- **Two states only:** `populated`, `empty` (exact keys). Deleted template `loading`/`error` sections —
  the sheet never reaches loading/error (loading = host button spin; empty = no sheet, snackbar on host).
- **Empty = no sheet.** `_chooseCopy` shows a snackbar on the settings host when copies.isEmpty; the sheet
  never opens. So `empty` draws the undimmed host + the «مفيش نسخ على حساب جوجل ده» snackbar in **info**
  tone. Host must not claim «آخر نسخة» (linked, zero copies): pill + card status → info «لسه ما عملتش نسخة».

## Kit mapping (honest)
- `AppBottomSheet` (handle + SheetHeader, radius 14, `AppTone.info` icon) — code edit: `icon` tone param.
- `DividedList` + `AppListTile` (`subtitle`, `trailing`, `showChevron:false` — all exist, verified).
- TrailingActionRow = `AppListTile.trailing: Text(«استرجاع»)` + `showChevron:false` (audit #1).
- Size subtitle «2.4 ميجا» → new `AppFormat` byte formatter + one ARB string (audit #2).
- SR label «استرجاع نسخة {day} {time}» via `aria-label` (audit #3).
- Empty snackbar info tone → new `CustomSnackBar.info` factory (reuses `_show(tone:)`, `AppIcons.info`);
  today only `success`/`error` exist. One-factory add. Logged (audit #5).

## Iterations
- **iter 1** — rendered populated + empty + 1.3×. Saw: clean exit (no PROBLEMS). Populated = dimmed
  settings host + sheet: info-tone restore circle, «اختار نسخة» + subtitle «آخر 3 نسخ على حساب جوجل»,
  3 rows newest-first (time hero, «2.4 ميجا» subtitle, trailing «استرجاع» primary-ink + restore glyph),
  dividers, no «نسخة جديدة». Empty = undimmed host, info pill «لسه ما عملتش نسخة», backup-card status in
  info tone (no «آخر نسخة» claim — linked/zero-copies), info snackbar «مفيش نسخ على حساب جوجل ده» (not
  red). 1.3× holds: rows + «استرجاع» grow, no overflow/clip. Changed: nothing — iteration 1 meets all
  audit P1/P2 fixes (#1 verb per row, #2 size subtitle, #3 SR aria-label, #4 info header, #5 info empty,
  #6 no new-backup). Host data kept consistent (newest row 2:14 م = pill = card «آخر نسخة»).
- **iter 2** — fixed 7 issues from review: (1) empty snackbar was covering the bottom nav → moved it
  above `.nav` as a flow item (survives 1.3×). (2) snackbar now mirrors the real `CustomSnackBar` build:
  `tone.solid` fill (`--c-primary`) + `onSolid` text, `--r-button` radius, trailing close ✕; dropped the
  invented raw-rgba shadow (rule 3). (3) removed `.dim { filter }` CSS trick — the scrim alone dims, as
  Flutter's barrier does. (4) replaced invented empty copy with real ARB: `backupNever` «لسه ما اتعملتش
  نسخة» (pill + card status) and `backupNote` (card footnote) — no «آخر نسخة» claim at zero copies.
  (5) dropped the sheet subtitle (was «آخر 3 نسخ…», false at 1–2 copies) — header «اختار نسخة» stands
  alone, count-safe. (6) added `.home-indicator{background:card}` so no undimmed grey strip shows below
  the sheet. (7) removed `role="list"/"listitem"` so each row keeps its button role for the aria-label.
  Re-rendered populated+empty+both 1.3× — clean exits, no overflow. Stopping at 2.

## Kit deltas for the decision stage
- `AppFormat.fileSize(bytes)` → «2.4 ميجا» + ARB key (audit #2).
- `CustomSnackBar.info(tone: AppTone.info, icon: AppIcons.info)` — reuses `_show(tone:)`; today only
  `success`/`error` (audit #5). `AppIcons.info` entry needed.
- `AppBottomSheet.icon` tone → `AppTone.info` at the call site (audit #4).
- `AppListTile.trailing: Text(«استرجاع»)` + `showChevron:false` + `semanticLabel` (audit #1, #3).
No `--p-*` proposal needed — every colour is a code token.

## Variant B


Family B = conservative evolution: keep the exact IA (AppBottomSheet + DividedList + AppListTile),
fix the audit P1/P2s inside existing kit params. No new surface, no «نسخة جديدة» primary.

## Plan (tokens are fixed — brand is the system, not a free axis)

- **Color/type/layout are pinned by the brief** (blue600 primary, Cairo, light-only, AppRadii, AppTone
  ladder). No bespoke palette — the "distinctive choice" here is *interaction clarity*, not a new look.
- **Component vocab:** AppBottomSheet (14px top radius, drag handle, SheetHeader) · DividedList of
  CompactRestoreRow · the dimmed settings host behind (reused from settings/settings variant-b).
- **CompactRestoreRow** (the one real change): AppListTile keeps its drill-in chevron **and** gains a
  compact tonal «استرجاع» button in `trailing`, plus the copy's size on the `subtitle` line.
  - trailing order (RTL): [استرجاع button] then [chevron e06e]. Row onTap and the button do the same
    thing (pop this copy → restore-confirm). Button = the verb the audit says is missing (P1 #1).
  - subtitle = size «2.4 ميجا» (P2 #2) — a byte formatter + one ARB string. Not a middle-dot chain.
- **Header icon → AppTone.info** (P2 #4): blue600 glyph in a blue100 circle, visible on the white sheet.
- **Empty** (P2 #5): the sheet never opens; draw the host settings screen with a **neutral/info**
  snackbar «مفيش نسخ على حساب جوجل ده» — info-tinted bar (blue100 / blue700 + info glyph), **not** red.

## Review against brief (anti-generic pass)

- No ALL-CAPS eyebrows, no 01/02 numbering (rows are newest-first copies, not a sequence — plain), no
  middle-dot meta chain (size goes on its own subtitle line per the audit), no gradients, one shadow.
- Not the SaaS-card kit: this is the app's own sheet archetype, reused verbatim; the only addition is a
  per-row verb the audit demands. Lowest blast radius = the point of family B.
- RTL: time «3:40 م» and size digits wrapped in `<bdi>`; drill-in chevron points left (e06e) as the
  app's AppIcons.forward mirrors under RTL; back-style chevrons unused here.
- Data is real: 3 Drive copies newest-first, Egyptian relative days («النهارده»/«امبارح»/«25 سبتمبر»),
  realistic sqlite sizes (~2.2–2.4 ميجا).

## States: populated, empty

## Kit facts (read before building)
- `CustomSnackBar` ships only `showSuccess`/`showError` (solid fill + onSolid text). The empty-state
  info snackbar is therefore a **new one-method add** `CustomSnackBar.showInfo(tone: info, icon: info)` —
  the one kit change this surface needs. White on blue600 solid = 4.63:1, passes AA, so it stays faithful
  to the kit's solid-fill snackbar anatomy rather than inventing a tinted bar.
- `CustomElevatedButton` → `ButtonSize.compact` = 36px, `TS.bold13`; tonal = container bg + onContainer
  ink + tone-color icon. The row «استرجاع» is that compact tonal info button; the row (min 48) is the
  real tap target and the button duplicates its action.

## Scope conflict (resolved)
- Task scope notes ask for a «نسخة جديدة» primary. Directions invariant + audit #6 both say **drop it**
  (a second backup path here duplicates the card's «نسخ دلوقتي»). Resolved: restore-only sheet, no primary.
  Row tap and the «استرجاع» button both pop the same `BackupCopy` → restore-confirm.
- SR label «استرجاع نسخة {day} {time}» (audit #3) goes on the **row** node, not the button:
  `AppListTile` wraps the row in `MergeSemantics` + `Semantics(button)`, so a trailing button merges in.
  The «استرجاع» button should be `ExcludeSemantics` (it duplicates the row's tap). Handoff note only.

## Iterations
- **iter 1** — built populated (dimmed settings host from settings-b + scrim + sheet; host drawn in its
  real `choosing` state: «استرجاع نسخة» button spinning «بنجيب النسخ…», «نسخ دلوقتي» disabled) and empty
  (host at rest, backup card = «لسه ما اتعملتش نسخة», info snackbar). Rendered populated/empty + 1.3×.
  Saw: all P1/P2s closed — per-row «استرجاع» verb (#1), size subtitle «2.4 ميجا» (#2), info-tone header
  circle (#4), info (blue solid) snackbar not red (#5), no «نسخة جديدة» (#6). 1.3× rows wrap cleanly,
  button + title hold. One flaw: the empty snackbar sat over the bottom nav.
- **iter 2** — raised snackbar above the nav, then reverted (below): `CustomSnackBar` draws at
  `bottom: s16 + viewPadding`, i.e. over the NavigationBar — a 66px offset is a concept the kit lacks,
  against family B. Back to `bottom: var(--s16)`.
- **iter 3** — fidelity pass (no design change): busy ghost button → centred spinner only (dropped the
  non-ARB «بنجيب النسخ…»); removed the snackbar `box-shadow` (it was grey950 as raw rgba, breaking the
  `--c-*`-only rule); «استرجاع» button height 40→36 (`ButtonSize.compact`) and its icon → `--c-primary-ink`
  (tonal `iconColor` = `tone.color` = blue700 for info). The 36px button keeps a 48dp hit area via
  Flutter's default `materialTapTargetSize: padded`, and the whole 48-min row is the real tap target.
  Re-rendered populated/empty, read the sheet. Clean. Done (3 iterations).

## Variant C


Skills: frontend-design:frontend-design · design:ux-copy · (audit: design-critique, a11y, ux-copy).

## Plan (frontend-design pass 1)

Subject: the restore-copy picker — a modal bottom sheet over dimmed `/settings`. Audience: one
Egyptian shopkeeper, anxious about losing data, deciding **which** Drive copy to bring back. Job:
scan ≤3 copies and restore the right one, fast, without fear.

Brand is fixed (brief): Cairo, Lucide, light-only, blue600/700, AppTone ladder, AppRadii. No palette
or type freedom to spend — the family differs by **IA + interaction**, not colour. So the "distinctive
choice" is the *information order*, not a new look.

- **Color:** tokens only. Sheet bg white; page behind scrimmed with `--c-on-surface` @ ~45%. Header
  icon tone `info` (`--c-primary-container` circle + `--c-primary-ink` glyph) — fixes audit #4 (the
  neutral grey circle that vanished). Restore action = info/primary tonal (non-destructive at this
  step; danger is reserved for the confirm sheet, per group directions).
- **Type:** Cairo. day = `TS.semi14` onSurface (lead); size = `TS.medium12` onSurface (promoted lead
  fact); time = `TS.regular12` onSurfaceVariant (demoted); header = `TS.bold18`.
- **Layout — LeadFactRow:** the family-C bet. The row **leads with the decision facts** (the full
  `backupWhen` when + the size), size promoted into the `AppListTile.badge` slot (the kit's
  `Row[Expanded(heading), mark]`), not muted on a subtitle. RTL:
  ```
  اختار نسخة            (↺ restore glyph in blue info tint circle)
  بيحتفظ بآخر 3 نسخ      (subtitle, reassurance — backupNote register)
  ──────────────────────────────────────────
  النهارده 3:40 م   [2.4 ميجا]      [ ↺ استرجاع ]
  ──────────────────────────────────────────
  النهارده 11:05 ص  [2.4 ميجا]      [ ↺ استرجاع ]
  ──────────────────────────────────────────
  امبارح 9:12 م     [2.3 ميجا]      [ ↺ استرجاع ]
  ──────────────────────────────────────────
  ```
  Keep the real `backupWhen` title (day + time — **do not split the ARB string or demote the time**;
  `BackupCubit` backs up on every pause, so same-day copies are common and the time disambiguates —
  audit #2). Size promoted to the `badge` slot = the family-C "size leads" move, distinct from A/B who
  both put size on the subtitle. «استرجاع» is an explicit per-row tonal button (fixes audit #1, restore
  glyph e148, ≥48 tall, SR label «استرجاع نسخة {day} {time}» per audit #3); whole row tappable → confirm.
- **Principles:** facts lead; one accent (info) carries the sheet; restore is a visible verb per row;
  the empty state reassures instead of alarming.

## Review against the brief (pass 2 — what I changed and why)

- **Rejected the title-only row.** The generic default (and today's code) is a single time string with
  a forward chevron. That gives no verb and hides size. Family-C move: keep the recency title, promote
  size into the `badge` slot (headline), add the «استرجاع» verb. Distinct from family A (size muted on
  subtitle, text «استرجاع», no chevron) and B (size on subtitle, chevron + compact button). Skimmed
  iter-a/iter-b: both put size on the subtitle and draw empty as a host snackbar — C differs on both.
- **Kept the time on the title (advisor fix).** My first plan demoted «3:40 م» to a second line and led
  with «النهارده» alone — but two of three kept copies are usually same-day, so two rows would share
  the scan target and size barely differs (2.4 vs 2.4). The time is the disambiguator; it stays in the
  `backupWhen` title. Size in the badge is the promoted lead fact. Logged that C uses the **badge** slot
  on purpose (the invariants line says "subtitle") so the decision stage doesn't read it as a miss.
- **No «نسخة جديدة» primary.** The computed task's scope note names one, but audit #6 (P2) and the
  group directions both say **restore-only — drop it** (a second backup path duplicates the card's
  «نسخ دلوقتي»; brief rule 10 = don't invent features). Group decision wins over the stale scope note.
- **No middle-dot chain.** Audit #2 + brief rule 11 forbid ` · `-joined meta. Day/size sit as a
  two-column headline (space-between), time on its own line — structural separation, not a dot chain.
- **Empty = info, in-sheet (chosen knowingly).** Audit #5: today empty shows a **red** error snackbar
  («مفيش نسخ…»), mis-signalling "no copies yet" as a failure. Audit sanctions "CustomEmptyView in an
  opened sheet." A and B both took the host-snackbar route; C takes the in-sheet `CustomEmptyView` so
  the empty state is reassuring and visible in-frame, and so the family reads differently at the empty
  state too. Restore-only means the sheet carries **no** «نسخ دلوقتي» CTA (that would re-introduce the
  dropped second backup path) — the body instead points to «نسخ دلوقتي» on the card, title = the real
  `backupNoCopies` «مفيش نسخ على حساب جوجل ده», `info` glyph, `showClose:true`, no button. Trade-off
  (advisor): an in-sheet empty is a modal whose only job is to be dismissed; accepted for clarity +
  family distinctiveness. Alt (neutral host snackbar) noted, not chosen.
- Header subtitle «بيحتفظ بآخر 3 نسخ» (the existing `backupNote` register). Deleted the template
  `loading`/`error` sections (only `populated`/`empty` required). No `rgba` shadow on the sheet — the
  scrim (`--c-on-surface` + opacity) does the separation.
- **Not a tell:** no ALL-CAPS, no `01/02`, no gradient, one shadow, info accent only.

## Iterations

- **iter 1 (populated + empty + 1.3×):** Built LeadFactRow per the revised plan — `backupWhen` title +
  size pill in the badge slot + info-tonal «استرجاع» button (restore glyph), newest-first same-day data
  (النهارده 3:40 م / النهارده 11:05 ص / امبارح 9:12 م, 2.4/2.4/2.3 ميجا). Header icon info. Empty =
  in-sheet info `CustomEmptyView` (backupNoCopies title, nudge to «نسخ دلوقتي», close). Dimmed settings
  host behind (family-C 3-group hub, DataSafetyHero lead). Render clean, no PROBLEMS. Saw: (a) size pill
  text grey500-on-grey050 computes to ~4.47:1 — just under AA; (b) host-nav labels at 0.625rem, below the
  11px floor; (c) at 1.3× the size pill on row 2 («11:05 ص», the widest when) wraps to a second line —
  graceful, no clip/overflow, the «استرجاع» button never squeezed.
- **iter 2 (polish):** host-nav → 0.6875rem (≥ floor). (First tried size ink `--c-on-surface`; superseded
  in iter 3 by the outline badge.)
- **iter 3 (faithfulness + a11y, advisor pass 2):**
  - Empty: removed the «نسخ دلوقتي» pill (a false affordance — restore-only forbids a second backup path
    in the sheet, and there's no `CustomEmptyView` button mapping). Body already names the button; copy →
    «دوس «نسخ دلوقتي» عشان تعمل أول نسخة» (matches the host hero line). `showClose:true`.
  - Row made faithful to `AppListTile(Row[Expanded(heading maxLines:2), badge])`: `.main` nowrap,
    `.when` `flex:1;min-width:0`, `.size` `flex:none`. At 1.3× the **title** wraps to two lines (day /
    «ص») and the size badge stays inline — what Flutter ships. Corrects the earlier "would ellipsize"
    note: `AppListTile` wraps (maxLines:2), it does not ellipsize at this length. Known 1.3× cost: «ص»
    orphans on line 2 of row 2 — acceptable, no clip/overflow, button never squeezed.
  - Size badge → **products §2 outline** `CustomBadge` (no fill, `--c-outline-variant` border,
    `--c-on-surface-variant` ink ≈ 4.8:1 on the white row — AA ✓), one shared kit variant, not bespoke.
  - Close button 44→**48×48** (brief rule 5).
  - Host hero (behind the scrim) gains «نسخ دلوقتي» + «استرجاع نسخة» so the sheet's and empty's copy
    references land. Grep findings folded into the mapping: `CustomElevatedButton` already has a
    `ButtonVariant.tonal` (container fill) → **no kit delta** for «استرجاع»; `DividedList` draws no outer
    border → the bordered list maps to `SectionCard(child: DividedList)`.
  - Re-rendered both states + 1.3×, clean, no PROBLEMS. Hierarchy day > restore action > size holds.

## Audit findings closed

| # | fix |
|---|-----|
| 1 (P1) | per-row «استرجاع» tonal button (restore glyph e148), verb now on every row; whole row still taps → confirm |
| 2 (P2) | size shown as a promoted badge-slot pill «2.4 ميجا» (no middle-dot chain) |
| 3 (P2) | SR `aria-label` «استرجاع نسخة {day} {time}» on each row |
| 4 (P2) | header icon → info tone (blue100 circle + blue700 glyph), visible on white |
| 5 (P2) | empty → in-sheet info `CustomEmptyView`, not a red error snackbar |
| 6 (P2) | no «نسخة جديدة» primary — restore-only, as directions + audit require (overrides the scope note) |

"What works" kept: two-step safety (pick → confirm), pure-kit composition, ≤3 divided 48dp+ rows,
relative-day Egyptian voice.

## Kit mapping (Flutter)

- `AppBottomSheet(title: backupChoose, subtitle: «بيحتفظ بآخر 3 نسخ», icon: AppIcons.restore, tone: AppTone.info)`.
- `SectionCard(child: DividedList(...))` of `AppListTile(title: backupWhen, badge: CustomBadge(outline,
  size), trailing: CustomElevatedButton(variant: tonal, tone: info, «استرجاع», restore glyph),
  showChevron: false, onTap: pop(copy))` + `Semantics(label: «استرجاع نسخة {day} {time}»)`.
- New kit/strings: `AppFormat` byte formatter + one ARB size string (shared with A/B). No new button
  variant (`tonal` exists); `AppIcons` already has `restore`/`info`; outline `CustomBadge` is the
  products §2 variant. Empty = `CustomEmptyView` in the opened sheet (info icon) — or a neutral host
  snackbar (alt, not chosen).
