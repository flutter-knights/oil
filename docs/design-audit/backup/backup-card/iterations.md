# backup/backup-card — iterations

## Variant A


Surface: the backup card **in the settings frame** (not bare). Family A = dense control board; backup
state surfaced in the app bar; the card collapsed to **one** StatusRail-accented row.
Required states (each a full settings frame): `unlinked`, `linked`.

## Plan (frontend-design: plan → review-against-brief)

Brand is fixed (brief): Cairo, blue600/blue700, light-only, AppTone ladder, AppRadii, Latin digits,
«ج.م». No palette/type invention — this is a kit-composition exercise, so "distinctive" = IA +
density + the status-forward row, not new colour/type. The one bold element: the **BackupStatusRow**
(health rail + promoted status line + inline actions) + the **app-bar backup chip**.

### Tokens — all from tokens.md (--c-* only)
- Page `--c-surface` #F5F7FA; cards `--c-card` white + 1px `--c-outline-variant`.
- Status inks (700): success `--c-success-ink`, warning `--c-warning-ink`, info `--c-primary-ink`,
  neutral `--c-on-surface-variant`. Rails/tints use containers.
- No `--p-*` needed.

### Type (TS)
- App bar title `bold18`; card title `bold15`; promoted status line `semi14` (up from the shipped
  `medium12` — audit P1#4); note `regular12` demoted; row labels `semi14`; subtitles `regular12`.

### Layout concept — card COLLAPSED to SettingRows in a DividedList (this is what makes it A, not B)
```
[ الإعدادات            ( ☁ آخر نسخة 2:14 م ) ]   ← app-bar BackupStatusChip (linked only; home's exact pill)
 ┌ بيانات المحل ───────────────── على الفاتورة › ┐
 │ محل الجنزوري للزيوت · 010 1234 5678           │
 │ شارع الجمهورية، المنصورة  (meta)              │
 ┌ اللغة            [ عربي | English ]           ┐
 │ العملة           ‹جنيه مصري · ج.م› (locked, no chevron) │
 │ حد النقص الافتراضي        [ −  3  + ]          │  (stepper size 32)
 ┌ النسخ الاحتياطي · Google Drive   (card=DividedList) ┐
 │ ☁  النسخ الاحتياطي · Google Drive  [نسخ دلوقتي]│  ← BackupStatusRow (icon=lineColor, trailing tonal btn)
 │     <promoted status line, semi14, lineColor>  │
 │     <note, regular12, linked only>             │
 │ ↺  استرجاع نسخة ──────────────────────────── › │  ← Row 2: entry to copies sheet
 ┌ تصدير Excel  (compact context only)           ┐
 [ 🏠  🧾  📦  👛  ⚙ ]  ← 5-tab nav, settings active
```
- **unlinked:** no app-bar chip (home hides it when `lastBackupAt==null`). Rail quiet (health ok).
  Icon neutral. Promoted line = shipped `backupNever` «لسه ما اتعملتش نسخة». No note. In place of the
  trailing «نسخ دلوقتي», a **full-width tonal-info «اربط Google Drive»** under row 1 (structure differs
  from linked, survives 1.3×). Row 2 «استرجاع نسخة» stays (restore is the recovery path).
- **linked = online + pending** (the realistic mid-day state — every sale sets `pending`; renders audit
  P1#2 which has no other render): app-bar chip «آخر نسخة 2:14 م». Rail quiet (health ok). Icon tinted
  **info** (proves P2#3 — not always green). Promoted line = **info** «في تغييرات لسه ما اتنسختش»;
  under it «آخر نسخة: النهارده 2:14 م» in **neutral** ink (not green — it isn't fully safe). Note shown.
  Trailing «نسخ دلوقتي» tonal-info. Row 2 «استرجاع نسخة» ›.

### Status line → tone/rail mapping (health tone only; rail quiet unless offline/failed)
| state | promoted line | line/icon tone | rail | sub-line |
|---|---|---|---|---|
| unlinked | لسه ما اتعملتش نسخة | neutral | none | — |
| ok, not pending | آخر نسخة: {when} | success | none (quiet) | — |
| **ok + pending (=linked render)** | في تغييرات لسه ما اتنسختش | info | none (quiet) | آخر نسخة: {when} (neutral) |
| offline + pending | هيتنسخ أول ما النت يرجع | warning | 3px warning | آخر نسخة: {when} (neutral) |
| failed | آخر محاولة نسخ ما نجحتش | danger | 3px danger | آخر نسخة: {when} (neutral) |
| running/restoring | بيتنسخ دلوقتي… / بيسترجع النسخة… | neutral | none | — |

### Copy decisions (design:ux-copy)
- Keep shipped **«نسخ دلوقتي»** over scope's «انسخ الآن» (audit §Microcopy) — deliberate deviation.
- New info line **«في تغييرات لسه ما اتنسختش»** (audit P1#2) + **«اربط Google Drive»** (audit P1#1):
  the only two new ARB keys; everything else is shipped.
- Address «شارع الجمهورية، المنصورة» (comma, not spaced em-dash — generic tell).

### Review against brief (anti-generic check)
- No cream/terracotta, no dark, no ALL-CAPS eyebrow, no 01/02 numbering, no gradient pills, no emoji
  (nav glyphs are Lucide). Middle-dot only where the shipped ARB already uses it («... · ...»).
- "quiet when ok": both required renders are health=ok, so the rail is OFF in both; the icon + line
  carry tone. Loud rail is reserved for offline/failed (table). Calm when safe, loud only when not.
- Reuse: SectionCard+DividedList, AppListTile shape (SettingRow), CustomSegmentedControl,
  QuantityStepper(32), CustomBadge outline (LockedBadge), CustomElevatedButton (tonal-info + ghost),
  BackupStatusChip (home, reused in the actions slot). Nothing reinvented.

## Iterations
- **iter 1** — built both frames; render clean (no PROBLEMS), 1.3× survives (no overflow, nav + rows
  intact). Saw: card correctly collapsed to DividedList rows (reads as A, not the shipped card);
  linked shows the info split «في تغييرات لسه ما اتنسختش» over neutral «آخر نسخة: النهارده 2:14 م»
  with an **info-blue** cloud icon (P1#2 + P2#3 both visible); unlinked differs by structure (full-width
  «اربط Google Drive», no app-bar chip) not just colour (P1#1); status line promoted to semi14, note
  gated to linked (P2#4/#5). Rail quiet in both (health ok) per the thesis. Minor: linked title wraps
  «النسخ الاحتياطي ·» / «Google Drive» beside the trailing button — authentic (shipped one-string
  title), legible, left as-is.
- **iter 2** — review fixes: (1) nav 10px→0.75rem and «الديون»→shipped «المديونيات»; (2) time bidi:
  dropped `dir="ltr"` on «2:14 م» (first strong char «م» → RTL isolate) in chip + when-line, kept LTR
  for phone + «Google Drive»; (3) **export drawn inline** as two scope groups («النهارده»: المخزون/
  النواقص/العملاء · «الشهر ده»: المبيعات/الأرباح) — the drill-in row was family-C behaviour in A's
  frame; now nothing opens that could stay inline; (4) backup card re-split: title on its own full
  line, «نسخ دلوقتي» beside the status/when block and **wraps full-width at 1.3×** (restores shipped
  Row→Column reflow, kills the 3-line title crush); (5) unlinked gains the scope's short explainer
  (neutral, no account/email wording — D2 holds); (6) stepper pinned LTR. Re-rendered unlinked+linked
  at 1x, 1.3x and --full: no overflow, nav + rows intact, both states whole. Done.

## Notes
- Visual button/stepper/segment heights (40/32/34px) mirror the real kit widgets, which pad to a 48px
  hit area (`light_theme` `tapTargetSize:padded`; settings & backup audits pass these). Every row ≥48px.
- Export card drawn **inline** (two scope groups, quiet outline buttons) as frame context — the real
  ScopeExportGrid is
  `export/export-card`'s own variant, not built here.
- New ARB (3): `backupPendingLine` «في تغييرات لسه ما اتنسختش» (P1#2), `backupConnect` «اربط Google
  Drive» (P1#1), `backupConnectHint` «نسخة من بياناتك تتحفظ على Google Drive، وترجّعها بسهولة لو حصل
  حاجة للموبايل» (unlinked explainer, no account/email wording — D2). Everything else is shipped.
  Reused `backupPill` «آخر نسخة {when}» exactly (time-only «2:14 م»).

## Variant B


Skills: frontend-design:frontend-design · design:ux-copy · (audit from design:design-critique/accessibility/ux-copy).

## Plan (frontend-design pass 1)

Brief pins everything visual (brand fixed, light-only, Cairo, Lucide, tokens). No colour/type
freedom to spend — family B's whole axis is **IA + interaction**, lowest blast radius. So the
"design plan" here is the conservative fix set, not a new look.

- **Palette/type:** code tokens only (`--c-*`). No `--p-*` needed. Status inks = 700 on white card.
- **Layout concept:** the shipped card shape untouched — leading icon + title row, status block,
  gated note, two-button footer. Two *looks*: unlinked (connect) vs linked (status + actions).

```
UNLINKED                                   LINKED (online + pending — the P1-2 state)
┌───────────────────────────────┐         ┌───────────────────────────────┐
│ [▣grey] النسخ الاحتياطي·Drive  │         │ [▣blue] النسخ الاحتياطي·Drive  │
│ خزّن بياناتك على Google Drive  │         │ (badge) في تغييرات لسه ما اتن..│  ← promoted status
│ وارجّعها لو غيّرت الموبايل      │         │ آخر نسخة: امبارح 8:15 م        │  ← secondary last-backup
│                               │         │ بيحتفظ بآخر 3 نسخ · بيكمل..    │  ← demoted note (linked only)
│ [  اربط Google Drive  ]       │         │ [ نسخ دلوقتي ] [ استرجاع نسخة ]│
└───────────────────────────────┘         └───────────────────────────────┘
```

## Review against brief (frontend-design pass 2)

- No AI tells: no ALL-CAPS eyebrow, no 01/02, the «·» in the title is the shipped ARB literal (not
  decorative), no gradient pill, no emoji. SoftStatusBadge carries real info, not decoration. OK.
- Conservative is the correct bet here (directions name B "the ship-it family"): every piece is
  shipped kit or a sales/products-decided extension. The only new bits: the ARB string «اربط
  Google Drive» and the pending info line «في تغييرات لسه ما اتنسختش» — both named in the audit.

## Audit fixes mapped

| audit | fix in variant B |
|---|---|
| P1-1 linked vs unlinked never signalled | two distinct looks; unlinked = explainer + single «اربط Google Drive» CTA (relabels first backup, no account UI — spec D2 holds) |
| P1-2 online+pending reads as safe | SoftStatusBadge info «في تغييرات لسه ما اتنسختش» promoted above the last-backup line |
| P2-3 icon fixed green | leading icon tinted with the status lineColor (grey unlinked, info-blue pending) |
| P2-4 status buried at medium12 under bold15 | status badge + last-backup line promoted (last line = semi14 / on-surface, one size across every sub-state), note demoted (regular12) below both, gated to linked |
| P2-5 note presumes linked | note hidden in unlinked |
| P2-6 Google Drive bidi | «Google Drive» wrapped in `<bdi dir="ltr">` |

Keep (What works): «نسخ دلوقتي»/«استرجاع نسخة» labels, SectionCard shape, tonal-info primary +
ghost restore split, 700 inks, Egyptian voice, button Row→Column reflow at 1.3×.

## UX copy (design:ux-copy)

- Unlinked explainer: «خزّن نسخة من بياناتك على Google Drive وارجّعها لو غيّرت الموبايل.» —
  plain Egyptian, says what + why, matches «النهارده»/«خالصة» register.
- Connect CTA: «اربط Google Drive» (audit-proposed, keep).
- Pending line: «في تغييرات لسه ما اتنسختش» (audit-proposed, keep). Info tone, not green.

## Linked tone ladder (only online+pending is rendered; rest documented for decision stage)

| sub-state | badge | last-backup line | icon tint |
|---|---|---|---|
| ok (backed up, no changes) | none | success «آخر نسخة: النهارده 2:14 م» (promoted semi14) | success green |
| **online + pending** (rendered) | info «في تغييرات لسه ما اتنسختش» | medium12 «آخر نسخة: …» | info blue |
| offline + pending | warning «هيتنسخ أول ما النت يرجع» | medium12 | warning amber |
| failed | danger «آخر محاولة نسخ ما نجحتش» | medium12 | danger red |

## Verified facts
- `chooseCopy()` (`backup_cubit.dart:73`) does **not** gate on `linked` — it authorizes via
  `repository.copies()`. So «استرجاع نسخة» is reachable from unlinked (the reinstall-restore case,
  spec found-copies flow). **Unlinked keeps both buttons:** «اربط Google Drive» + «استرجاع نسخة».
- `info.onContainer` = blue700 (`app_tone.dart:31`) → soft-info badge ink = `--c-primary-ink`. OK.
- `CustomBadge` = `TS.semi11` + 12px icon (`custom_badge.dart:40-41`); promotion comes from the
  filled chip at the top of the block + the demoted (below-both) regular12 note.
- Backup button icon = `AppIcons.backup` (e088), not cloud-upload.
- Flutter handoff: `_leastButtonWidth` must add `backupConnect` to the labels it measures so the
  unlinked Row→Column reflow triggers on the right word.

## Rendered in context
Shown inside the full settings frame (shop card, prefs card, **backup card**, export card) — the
card is the focus, drawn in place as the first router-injected extra card. Context cards reuse the
settings variant-b frame for cross-surface consistency.

## Iterations

- **iter 1** — Built both states in the settings frame (context cards reused from settings-b;
  backup card is the focus). Render clean, no PROBLEMS. Sheet + 1.3× reviewed:
  - Unlinked: neutral-grey icon, promoted explainer, «اربط Google Drive» (tonal-info) +
    «استرجاع نسخة» (ghost, reachable per `chooseCopy`), no note. Reads clearly "not set up yet."
  - Linked (online+pending): info-tinted icon, soft-info badge «في تغييرات لسه ما اتنسختش»
    promoted above a secondary «آخر نسخة: النهارده 2:14 م», demoted note, «نسخ دلوقتي» +
    «استرجاع نسخة». All P1/P2 fixes land.
  - 1.3×: survives — no overflow/clip. «Google Drive» wraps inside its half-width button but both
    buttons stay aligned; the shipped Flutter Row→Column reflow (with `backupConnect` added to the
    measured labels) is the handoff. Added `<bdi dir="ltr">` on the connect label (brief rule 6).
- **iter 2** — Re-reviewed 1.3× + `--full` sheets:
  - Connect button wrapped as two flex items at 1.3× (`اربط` | `Google Drive` with an 8px gap,
    unbreakable nbsp). Wrapped the whole label in one `<span>` so it breaks as «اربط» / «Google
    Drive» — now fits the half-width button with no overflow.
  - `--full` confirmed the export card renders complete below the backup card in both states.
  - **P2-4 made real:** `.bk-last` was still shipped-`medium12` (the exact size the audit flags).
    Promoted it to 0.875rem/600 on-surface ink, one size in every linked sub-state (so Flutter
    doesn't resize on badge presence); note stays regular12 grey beneath. Status now visibly
    outranks the note in the render.
  - Fixed unused `.bk-badge.success` ink from success-ink → on-surface (matches verified
    `success.onContainer` = grey950) for the decision stage.
  - Stopped at iter 2: faithful, conservative, every audit finding closed and visible in render.

## Variant C


Family C thesis: data-safety leads the hub. The backup card is restyled from a titled
`SectionCard` with a quiet `TS.medium12` status line into a **status-forward hero** — the status
is the loud line, «آخر نسخة: {when}» a quiet line beneath (no middle-dot meta chain). Rendered
**in context** at the head of the family-C settings hub (group «بياناتك», hero + ExportIntentRow),
mirroring `settings/settings` variant C so the decision stage reads one hub.

## Plan (frontend-design pass)

**Not a from-scratch brand** — brand + kit are fixed. "Distinctiveness" here = IA/interaction, not
palette. The one bold move is making backup the hub's hero, so the status is readable across the
room, not buried under a `bold15` title.

- **Composition** (borrows debts `TotalHeroHeader`): `SectionCard` → Row[ status-tinted icon chip ;
  Column( **status headline** · «آخر نسخة: {when}» sub ) ] then an action Row beneath. The headline
  is the hero — the thing checked in two seconds — so it is `bold18`, not `medium12`.
- **Icon tint carries status** (closes audit P2 #3): one `AppIcons.backup` glyph in a 44px chip,
  tinted with the state's `lineColor` (info / success), never a fixed green.
- **Three honest status lines** (vocabulary): unlinked, linked-safe, linked-pending. The
  online+pending line (audit **P1 #2**) is its own info-tone state «في تغييرات لسه ما اتنسختش»,
  not a fall-through to the green «آخر نسخة».
- **Linked ≠ unlinked** (audit **P1 #1**): different headline, tone, button set.

### States (exact keys: unlinked, linked; + pending to prove the honesty fix)

| state | icon tint | headline | sub | primary | secondary | note |
|---|---|---|---|---|---|---|
| unlinked | info | «اربط Google Drive» | «نسخة من بيانات المحل على جوجل، لو الموبايل ضاع أو اتغيّر» | filled «اربط Google Drive» (stacked, full-width) | ghost «استرجاع نسخة» | hidden (gated to linked) |
| linked | success | «بياناتك محفوظة» | «آخر نسخة: النهارده 2:14 م» | tonal-info «نسخ دلوقتي» | ghost «استرجاع نسخة» | «بيحتفظ بآخر 3 نسخ · بيكمل لوحده أول ما النت يرجع» |
| pending | info | «في تغييرات لسه ما اتنسختش» | «آخر نسخة: امبارح 8:30 م» | tonal-info «نسخ دلوقتي» | ghost «استرجاع نسخة» | gated note shown |

### Copy decisions (design:ux-copy, Egyptian register)
- Keep shipped strings verbatim: «نسخ دلوقتي», «استرجاع نسخة», «آخر نسخة: {when}», «بيحتفظ بآخر 3
  نسخ · بيكمل لوحده أول ما النت يرجع». New (audit-proposed): «اربط Google Drive» (button + unlinked
  headline), «في تغييرات لسه ما اتنسختش» (pending line).
- **No invented feature (advisor catch):** the unlinked sub must NOT promise a daily/auto backup —
  the app has no scheduled copy (CLAUDE.md / backup spec D2: backup runs only while the app is open).
  Sub says only what's true: a copy on Drive against a lost/changed phone. Drop «كل يوم».
- **Unlinked headline = «اربط Google Drive» (advisor catch):** «بياناتك مش متنسخة» is *false* for a
  reinstall — Auto Backup is off, so a reinstalled phone starts unlinked yet Drive already holds the
  shop's data (tapping connect from this very state opens found-copies). «اربط Google Drive» is true
  for both fresh install and reinstall, and is the plain reading of the vocabulary.
- **Open question (decision stage):** the unlinked headline echoes the «اربط Google Drive» button.
  Accepted as the lesser evil vs a sometimes-false headline; flag for the owner — could drop the
  button label to an icon-led «اربط» short form, or demote the headline to a service kicker.
- **Header semantics / «Google Drive» naming:** family C makes *status* the hero, so the
  `backupTitle` can't sit above it as an eyebrow. The `header:true` role moves to the «بياناتك»
  `SectionHeader` (`<h2>`). To keep the service named in every state (linked loses it otherwise), a
  muted, bidi-isolated «Google Drive» provenance tag sits in the hero's trailing corner — the one
  accessory that earns its place on a "where's my data" screen, and it isolates the Latin run
  (closes audit P2 #6). «استرجاع نسخة» is the entry to the backup-copies sheet.

### Consistency with the sibling hub (advisor catch)
- Mirror `settings/settings/variant-c.html`: `1.375rem` bold headline (not bold18), 44px tinted
  chip, `0.8125rem` sub, tonal `primary-container` + ghost buttons — so the two files agree when the
  decision stage reads the hub across surfaces. Unlinked primary is the filled CTA (strongest
  affordance for the one connect job). Copy its screen CSS + hub body; vary only the hero per state.
  Leave `variant-a.html` (another builder's file) untouched.

### Review against brief (anti-template check)
- No ALL-CAPS eyebrow, no `01/02` numbering, no middle-dot meta chain (the «آخر نسخة» line is a
  labelled sentence, the sub sits on its own row — the audit's P1 #2 and the "no middle-dot" rule
  both push the «آخر نسخة» off the status line).
- One shadow level, tonal surfaces on grey page, `--c-*` vars only, rem text / px else.
- Hero tint is the one accent; everything else is quiet kit. Spend boldness once = the hero line.

## Iterations
- **iter 1** — rendered unlinked/linked/pending + 1.3×. Saw: three status tones read instantly;
  tint carries state; «آخر نسخة» on its own line; note gated to linked/pending; 1.3× (linked) wraps
  the headline to 2 lines, buttons stay side-by-side, no overflow. Nit: unlinked said «Google Drive»
  three times (headline + provenance tag + button). Changed: dropped the provenance tag from the
  unlinked state only (headline already names the service); kept it on linked/pending where the
  headline doesn't.
- **iter 2** — re-rendered unlinked + pending, pending at 1.3×. Pending headline wraps to 3 lines at
  1.3× beside the tag — readable, no clip/overflow. Nit: unlinked filled «اربط Google Drive» wrapped
  to 2 lines at 50% width. Changed: stacked the unlinked buttons full-width (`.hero-btns.stack`) —
  matches the real card's Row→Column reflow and gives the one connect job a full-width CTA, restore
  full-width beneath. Final renders clean on all three states; render.mjs exits 0 (no PROBLEMS).

- **iter 3** — ran 1.3× on all three states + `--full` on linked (both exit 0, no PROBLEMS). 1.3×:
  unlinked headline one line + stacked buttons full-width; linked headline wraps 2 lines; pending
  wraps 3 lines beside the tag — all clean, no clip/overflow. Confirmed `ButtonVariant.filled` exists
  in `custom_elevated_button.dart:7` (`enum ButtonVariant { filled, tonal, ghost, text }`), so the
  unlinked CTA maps to `CustomElevatedButton(variant: ButtonVariant.filled)` — no kit delta.

## Result
- **States:** unlinked (connect CTA, honest sub), linked (success «بياناتك محفوظة»), pending (info
  «في تغييرات لسه ما اتنسختش»). Renders: `renders/variant-c--{unlinked,linked,pending}.png`,
  `--sheet.png`, `--linked--ts1.3.png`, `--pending--ts1.3.png`.
- **Audit closed:** P1 #1 (linked≠unlinked — different headline/tone/buttons), P1 #2 (pending is its
  own info state, no green fall-through), P2 #3 (icon tinted by status), P2 #4 (status promoted to the
  hero line, note demoted), P2 #5 (note gated to linked/pending), P2 #6 («Google Drive» isolated).
  Kept from "What works": tonal-info «نسخ دلوقتي» / ghost «استرجاع نسخة» split, per-state honesty,
  Egyptian voice, header role (moved to the «بياناتك» SectionHeader).
