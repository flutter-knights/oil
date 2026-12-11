# Judge (UX / visual / a11y / RTL): oil-change reminder, variants a-d

Scope: user chose parts A (at the sale: 08 + invoice caption) and B (later: due list). Owner changes oil in the shop.
Skills used: design:design-critique, design:accessibility-review, design:ux-copy, impeccable, ux-ui-audit:ux-ui-audit, audit-suite:audit-as-ux-eng, audit-suite:audit-as-a11y-eng, fairmind-design:wcag-quick-reference, ui-color-palette:ui-color-palette-audit-palette (token pairs computed by hand from `:root`; palette MCP not needed, brand fixed).
Evidence: `_tools/probe.mjs` (rtl+core) on every state (a: 9, b: 9, c: 9, d: 11) at 390x844 light, outputs `/private/tmp/claude-501/s/868795923311/scratchpad/probe-{a,b,c,d}.json`; my own tap-target sweep (`tap.mjs`, same dir) because the core probe counts only `<button>`/`[role]` and C draws its controls as `<a>`/`<div>` (probe saw 0 targets in C); HTML greps; 8 plain/ts sheets + 2 singles (10 image reads).

## Scores (1-5)

| | hier | brand | rtl | a11y | density | jobs_fit | flutter (5=cheap) | perf |
|---|---|---|---|---|---|---|---|---|
| A home card + due list | 4 | 5 | 4 | 4 | 4 | 4 | 4 | 4 |
| B sales-tab segment | 4 | 5 | 4 | 3 | 4 | 4 | 3 | 4 |
| C by car | 3 | 4 | 4 | 3 | 3 | 3 | 2 | 4 |
| D morning queue | 4 | 4 | 4 | 4 | 3 | 3 | 3 | 4 |

## Measured numbers (probe + sweep)

| | contrast fails (nodes / distinct pairs) | targets < 48px (my sweep) | overflow | numerals | physical CSS | smallest text |
|---|---|---|---|---|---|---|
| A | 0 | 1: host backup chip 126x31 (entry) | 0 | Latin only, 0 Indic | `.opt` border-left/right (rule stepper, LTR control, fine) | 0.625rem (10px) in PDF mock `.paper .tot .cur`; 10 rules at 0.6875rem |
| B | 0 | segment 173x44 on 8 of 9 states; 08 back 40x40; 08 icon buttons 44x44 | 0 | Latin only | 0 | 0.6875rem |
| C | 7 / 3 | host chip 131x31; «عرض الكل» 71x40 | 0 | Latin only | 0 | **0.5625rem (9px)** `.money small` (the ج.م on every money value) |
| D | 1 / 1 (disabled «احفظ الرقم» 3.9) | 0 | 0 | Latin only | 0 | 0.6875rem |

- No variant has raw hex outside `:root` and the template toolbar (the 17 "hits" in A are `&#9646;` entities). No `اتبعت`, no km, no `فاتك/اتأخرت`, no dark theme, no emoji in any of the four.
- Probe leads checked and dropped: plural hits ("143 الشهر ده", "2 جركن مقفول") are host copy; bidi hits all `containsLatin:false`; A's `letterSpacing 0.02em` on plate chips is spaced single letters, harmless, but set it to 0 anyway; B's "انت" spelling hit is dialect.
- Token pair audit (computed from `:root`): success-ink on success-container **4.47** (fails 4.5), on-surface-variant on primary-container **4.22**, on success-container 4.31, on-surface-variant on surface 4.50 (zero margin), success-ink on card 5.02, warning-ink on warning-container 4.71, danger-ink on danger-container 5.14, primary-ink on primary-container 4.96, on-primary on primary 4.63, outline on card 3.38 (ok for borders). The app's own tonal-green WhatsApp pair is 0.03 short for text; it passes only because A/B/C use it on an icon-only button (3:1 rule).

## Per-variant findings

### A, home card + due list (recommended base)
- Strength: home card sits under the two tiles, three rows each with name, plate chip, status word+icon, "غيّر من 6 شهور", and a 48px send. Home to WhatsApp open is 1 tap, which beats jobs.md's 2-tap target. List shows 4+ rows at 1.3x (ts sheet).
- Strength: one memorable device, the plate chip as row key, so two cars read as two rows without labels. Status = word + icon, never colour alone; amber is the only status colour.
- Strength: first-run is a calm callout («لقينا 300 عميل... 87 معاهم رقم»), one ghost «ابدأ من النهارده», and a collapsed «قبل ما نبدأ · 81» that never reaches the home count.
- Defect: 08 sentence is 12px, one line, below the preview and above the footer; easy to miss and no override. It is the only A-part surface and it is the weakest element in A.
- Defect: icon-only identical green buttons on every row; each needs an accessible name with the customer («ابعت لـ خالد منصور»).
- Defect: no draw of the debt caption (A's chat shows the plain caption).
- Defect: 0.625rem text in the PDF mock; host chip 31px.

### B, sales-tab segment
- Strength: one-row grammar `[body][send 48]`, groups «اتفكّروا من قريب / بدون تليفون / قديم», inline «زوّد رقمه +» on the row (best no-phone handling), first-run ladder with the arithmetic (158 + 123 + 19 = 300), two buttons «ابدأ من النهارده» / «اشتغل عليهم», and the explicit note «واتساب، مش التطبيق» on the chat state.
- Defect (measured): segment 173x44, 08 back 40x40, icon buttons 44x44: breaks the 48px hard rule on 8 of 9 states.
- Defect: it re-shapes 02, the busiest data screen (day navigator, three metric tiles, search); contract says 02 gets nothing. Cost is a refactor of `SalesView`, not an add.
- Defect: first row starts about 250px down (segment, search, hint, group header). Home to send is 4 taps (sales tab, segment, row, WhatsApp).
- Defect: 08 strip with 3|4|6 chips above the preview eats the prime area; at 1.3x the paper is a sliver (ts sheet).
- Discoverability fix is real: count on the segment and on the bottom-nav sales icon.

### C, by car
- Strength: plate is the title, the car page lists history and links the owner's other car; best two-car model. Words «فات 3.5 من 2.5 شهر» say the gauge.
- Defect: row = plate, badge, owner·oil, gauge, gauge words, date: 4 lines at 1.3x; densest, hardest to scan. The gauge (tick at due, track to 1.5x) is a custom painter that duplicates what the badge and words already say.
- Defect (measured): 3 contrast pairs fail: success-ink on success-container 4.47 (caption highlight in 08 and chat), grey on blue «مقترح» badge 4.22; 9px «ج.م» (hard floor is 11px).
- Defect: 08 gets a car card with gauge and a stepper above the preview; the per-plate stepper is a feature the brief did not ask for. Entry on home is a small pill that disappears at 0: easiest to forget.
- Defect: controls are `<a>`/`<div>` (2 real buttons in the file); fine as a mock, but nothing here proves focus order.

### D, morning queue
- Strength: the card is the clearest single decision on screen (name 24 bold, plate, last change, next, the message, one green «افتح واتساب», two exits). Home hero line «النهارده كلّم 6 عملاء» is the least forgettable entry.
- Defect: list rows carry no send; only the queue sends. Home to WhatsApp is 3 taps (ابدأ, card, واتساب), and a lookup is search + tap + send. Misses the "row sends in 1 tap" outcome.
- Defect: daily cap (8) hides due customers by design; jobs.md says cap 15 with a counter, never silent.
- Defect: the message is shown on the card and again in WhatsApp (duplicate); at 1.3x the preview is cut under the footer (ts sheet).
- Defect: disabled «احفظ الرقم» 3.9:1; at 1.3x the 08 preview is a sliver under the chips.
- First-run asks a decision (radio list 14/31/56) before any work.

## Answers

1. No in-app composer. WhatsApp's own prefilled compose (`ACTION_SEND` + `jid`, contract 7.7) is the review step: all four draw the `reminder-chat` state with the text in the box; B and D label it «واتساب، مش التطبيق». Add only a read-only sample of the message on the rule screen.
2. B's ladder (158/123/19 with a reason for each) plus A's collapsed «قبل ما نبدأ» and a single undoable «ابدأ من النهارده»: both never ask a question before showing work. C's 3/6/12 control with live counts is good but is a decision on day one; D's radio list likewise.
3. Cheapest at the counter and least forgotten: the home card (A): home is the first tab, rows send in 1 tap, it sits above the fold. B hides behind a tap but the nav badge saves it; D's hero is loudest but costs 3 taps; C's pill is smallest and vanishes at 0.
4. It helps, if it is one month-only line and comes after the totals: it is the only thing that tells the customer when to return, and it replaces the windshield sticker. Risk: with a debt the caption already carries invoice, total, remaining and owed; a sixth fact reads as noise. None of the four drew the debt caption: put the sentence on its own line after the greeting/total block and before the debt lines, or skip it when `owed > 0` on first release.
5. One pushed «قاعدة التذكير» screen from a sliders button in the list header (A's and D's pattern), not Settings (no storage at v1) and not per car. B's sheet needed a scrolling sheet taller than the frame at 1.3x. Per-sale 3|4|6 override on 08 is phase 2.
6. Two cars: C best (plate is the title), A and B equal (one row per plate); D worst. No phone: B best (inline «زوّد رقمه +» on the row, own group), A close (group + sheet), D worst (disabled primary at 3.9:1).
7. See below.

### What to cut from A to ship in about 2 days
Keep: home card (3 rows, send), the due list (one list, no filter chips), 08 line, caption sentence, text-send intent, a `{key: openedAt}` log that greys the row for 14 days, «غيّر خلاص».
Cut: urgency chips; the rule screen (constants in code, per contract); own-gap median (default interval only); «بعدين» snooze and «العربية اتباعت»; undo snackbars; «زوّد رقمه» sheet (show «بدون تليفون» badge only); the collapsed «قبل ما نبدأ» group (use a 90-day cutoff plus a stored `startedOn`).
Not cuttable: 03 must ask phone and plate on a cash sale with engine oil (contract 6.1), else the list holds past آجل customers only.

## best_parts to graft
- A: home card rows (plate chip, badge, send 48) and the first-run callout + collapsed group.
- B: first-run ladder arithmetic; inline «زوّد رقمه +» on the no-phone row; «واتساب، مش التطبيق» note on the chat state; exits sheet wording «غيّر خلاص / فكّرني بعدين / العربية اتباعت».
- C: plate as the key and the words «فات 3.5 من 2.5 شهر» (as text, no gauge).
- D: 08 chips «فكّره بعد 3 | 4 | 6 شهور» (phase 2) and the exit «غيّر عند حد تاني».

## Cross-cutting fixes
1. Draw the debt caption with the next-change sentence; none did.
2. Draw 03's phone+plate on a cash sale; the A and B lists are empty without it.
3. Text on the tonal green must not be success-ink on success-container (4.47); use on-surface or success-ink on card (5.02).
4. Raise every text under 0.6875rem (C 0.5625rem, A 0.625rem); make the host backup chip a 48px hit area.
5. All targets 48px, including segments and 08 icon buttons (B 40/44).
6. Per-row accessible name with the customer's name; status as word + icon (already true).
7. 1.3x: keep the 08 preview readable (do not stack chips and stepper above it) and keep the message in the footer area uncut.
8. Never «اتبعت»: keep «فتحنا واتساب» and «اتفكّر»; never a green sent state.
