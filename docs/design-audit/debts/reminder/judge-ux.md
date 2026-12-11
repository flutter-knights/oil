# Reminder: UX / visual / a11y / RTL judgement

Evidence: `probe.mjs` (rtl, core, heuristics, perception) on list, due, statement, composer for A-D; a Playwright pass over all 7 states for target sizes and «ج.م» font sizes; a Range-rect bidi test on every phone; 4 render sheets plus 5 single renders (3 at 1.3x); the HTML; contract.md, research.md, judge-flutter.md (read last). Builder self-scores ignored. An earlier partial judge-ux.md was re-verified claim by claim: one claim dropped (C bidi, below), the rest kept.

## Scores (1-5; flutter_cost 5 = cheapest, perf 5 = safest)

| | hierarchy | brand | RTL | a11y | density | jobs_fit | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|---|
| A On the customer | 4 | 3 | 5 | 3 | 4 | 3 | 4 | 5 | 31 |
| **B Triage on 06** | 4 | 4 | 5 | 4 | 3 | 4 | 3 | 5 | **32** |
| C Reminder round | 4 | 4 | 5 | 3 | 3 | 4 | 2 | 4 | 29 |
| D Ageing first | 3 | 3 | 5 | 3 | 3 | 4 | 2 | 4 | 27 |

Shared, measured: 0 Arabic-Indic digits, 0 letter-spacing, 0 physical CSS, 0 overflow, 0 truncation, no raw hex outside `:root`, no auto/bulk-send promise, no «متأخر» in any message. Every phone renders LTR (Range test: 0 reversed, all four files).

## measured_defects

| var | defect | evidence |
|---|---|---|
| A | «ج.م» under the 11px floor | `.money .cur{font-size:.5em}` (line 118): 7.5px on 8 of 9 row amounts, 9px on the 07 hero (5 of 8). Brief rule 5; the kit's `MoneyText` uses 11px minimum |
| A | targets under 48 | «رتّب بالأقدم» 101x36 (115x36 when renamed), tone buttons «خفيف»/«بالتاريخ» 140x44, switch 52x32, back/call 40x40 |
| A | claims a send the app cannot know | snackbar «اتبعت التذكير لورشة الحاج مجدي» |
| A | step missing | the chooser between «فكّره» and the composer is not drawn (iter-a "Not drawn"); 4 taps 06→07→«فكّره»→chooser→composer |
| A | "who is due" is weak | a callout and a sort toggle, no filter: due rows stay mixed with the rest |
| B | densest 06 | Hick 4.32 (composer 4.52); 22 controls, 19 on screen one; 71-74% of text bold. At 1.3x chips wrap to 2 lines, rule to 3, only 3 rows visible |
| B | two green WhatsApp controls on 07 | app-bar filled WhatsApp (PDF) + hero «فكّر» 65x48 |
| B | snackbar off-kit | `.snack` is `--c-on-surface`; `CustomSnackBar` is tone-solid green with no action, so «تراجع» needs a kit change |
| B | copy | «وانت اللي بتدوس» (should be «وإنت»); «ابعت كشف الحساب PDF بدالها» replaces the text instead of adding to it |
| C | contrast 4.47:1 | queue pill «ورشة الحاج مجدي» 12px green700 on green050 (needs 4.5) |
| C | two filled primaries on 06 | probe `competingPrimaries`: «مديونية قديمة» + «فكّر المتأخرين (5)» |
| C | 07 gets a second green CTA (324x48) and the bubble is clamped to 3 lines | seller sends text not fully read; open invoices fall below the fold |
| C | "late" vocabulary | «تذكير المتأخرين», «فكّر المتأخرين» (research.md: don't). Dropped earlier claim: `<bdi>` without `dir` (31x) does render LTR in Chrome, 0 reversed |
| D | contrast 4.47:1 on the main control | «فكّره» 15px/700 green700 on green050 (not large text); same on caption «الرسالة اللي هتتبعت» 12px |
| D | "due" by colour alone (1.4.1) | rule line «الزرار الأخضر يعني محتاج تذكير»; 8-11 icon-only WhatsApp buttons, grey ones also send |
| D | density and order | At 1.3x only 2 rows; group headers put حسن علي 1,500 above 12,400, breaking 06's known order; reminder logged with ✕, no «تراجع» |
| D | three surfaces changed | 06, 07 (two greens), home card with a segmented control |
| all | «خالصة» badge 4.47:1 | the kit's success badge (pre-existing, 11px) |
| all | new data not labelled a proposal | 0 hits for «مقترح»/"proposal" in all four HTML (contract rule 2); only A, C, D say so in iter logs |

## best_parts

| var | element | why |
|---|---|---|
| A | 07 hero: blue «تسجيل دفعة» (230x48) + tonal «فكّره» (86x48), app bar keeps only call | One green control, payment stays primary |
| A | composer bubble with the attached PDF chip | Seller sees exactly what leaves in the shop's name |
| all | row meta: clock «أقدم فاتورة من 47 يوم» (amber only when due) + «اتفكّر امبارح» | Jobs 2 and 3 on the row, no red stamp |
| B | chips «الكل 8 · محتاجين تذكير 5 · اتفكّروا 1» + a rule line bolding «30 يوم» and «7 أيام» | Rule readable at a glance, count is the signal. 0 contrast fails, 0 targets under 48 in all probed states |
| B | reminded row stays in place, marked «اتفكّر النهارده» | Nothing jumps under the thumb at month end |
| B | due-empty «أقرب حد هيحتاج تذكير: كراج النور · بعد 6 أيام» + «اعرض الكل» | Empty state with a next step from existing data |
| B | snackbar «اتسجّل تذكير ورشة الحاج مجدي» + «تراجع» | Honest wording plus undo |
| C | caption «تاني تذكير، فيها تاريخ أقدم فاتورة»; undo line; summary «4 فكّرت / 1 اتخطى · 17,440 ج.م»; phoneless last | Tone follows history, ledger-style close |
| D | group header «أكتر من شهرين · عميلين · 4,140 ج.م»; «من 120 يوم» for an old debt | Ageing as data; opening debts not called «فاتورة» |
| D | home «فلوس محتاجة تتلم» at the same height as the top-three card | Signal without growing home |

## cross_cutting_fixes

1. One green WhatsApp control on 07 (Q1).
2. «ج.م» via `MoneyText` sizes, never under 11px. No green700-on-green050 under 18.66px bold: on-surface text plus a green icon.
3. Every row: age («أقدم فاتورة من N يوم», amber only when due) + «اتفكّر ...». Due never by colour alone: text and icon.
4. Text-only send; the PDF is an optional add-on sent with the text, never instead of it (judge-flutter prefers dropping the switch; a sheet row is acceptable).
5. Log at handoff only when WhatsApp opened; on return show «اتسجّل تذكير {name}» + «تراجع». Never «اتبعت». Needs a `CustomSnackBar` action.
6. Label «آخر تذكير» and the 30/7-day rule as the proposal (hydrated log, N fixed).
7. Full message visible before WhatsApp opens (no 3-line clamp). Phone in the text wrapped with LRM/isolates, since WhatsApp has no `<bdi>`.
8. No «متأخر» on screen or in the message: «محتاجين تذكير».
9. Calendar-day counting for ages (DST, per judge-flutter).

## recommend_base: **B**

B is the only variant that answers "who is due today" with a countable, explainable filter (chips + rule line), keeps 06's amount order, reminds in 2 taps (row «فكّر» → preview → WhatsApp), and is cleanest measured (0 contrast fails, every target at least 48). Fixes on top: take A's 07 merge (one green control), drop the «اتفكّروا» chip (Hick 4.32 down; rows already show state), keep the «فكّر» button outside the tile's InkWell (judge-flutter), use C's rule-picked tone, D's age badge on 07's invoices.
Disagreement with the Flutter judge, who picks A on cost: A is a good phase 1 (07 composer plus the shared floor, 3-4 d) but it has no filter, 34 sub-11px «ج.م» to fix and a missing chooser step; its due callout answers job 2 less well than B's chip. Because the floor (`sendText`, hydrated log, due rule) is shared, shipping A's 07 first and layering B's chip next costs no rework.

## Answers

1. **Merge into the one green action.** 07's hero gets a tonal «فكّره» beside «تسجيل دفعة»; the app-bar WhatsApp goes. It opens the existing «تبعت إيه على واتساب؟» sheet with «تذكير بالحساب» as first, recommended row above the PDF rows. With nothing owed the control reads «واتساب» as today. Two greens (B, C, D) open the same chat for different reasons; research.md says don't.
2. **Keep amount order** (ARB «مرتبين من الأعلى مديونية»; matches home's top three). Surface due with B's chip «محتاجين تذكير (5)» and the rule line inside the filter, plus the age/«اتفكّر» line on every row. A sort switch (A, D) reorders without answering "who"; age groups (D) break the known order and show 2 rows at 1.3x.
3. **Later.** C needs a route, a hydrated round, a resume hook and a summary (cost 2). B's filtered list with in-place «فكّر» already gives a month-end run at 2 taps a person. Build C as a thin sequencer over the same composer once reminders are used.
4. **Record when WhatsApp opens, confirm on return with «تراجع».** Asking costs a tap per person (10 at month end); silent logging with no undo (D) can hide a debtor for 7 days after a backed-out send. Wording «اتسجّل تذكير {name}», never «اتبعت».
5. **Tone by history (rule-picked), no switch.** First reminder light: «أهلًا يا {name}، إزيك؟ بنفكّرك بس إن حسابك عندنا في {shop} {amount} ج.م. لما تعدّي علينا تبقى تسدّد. شكرًا ليك.» Later ones dated: «...وأقدم فاتورة من {date}. يا ريت تعدّي تسدّد الأسبوع ده. شكرًا.» A caption says which; the seller can edit in WhatsApp. The phone line («ولو عندك سؤال كلّمنا على {phone}») is optional: the message already comes from the shop's own number, so drop it (judge-flutter agrees). PDF off by default, available as a sheet row for «كام بالظبط؟» (job 5). A and D default to «بالتاريخ» on a first reminder, which is pushier. «أهلًا يا ورشة الحاج مجدي» reads stiffly for a business name but matches the existing `whatsappStatement` caption: keep it.

## Skills used

`design:design-critique`, `design:accessibility-review`, `design:ux-copy`, `impeccable` (critique mode; no PRODUCT.md, judged against brief.md and contract.md, no interview, no edits, launcher not run), `ux-ui-audit:ux-ui-audit` (Arabic/RTL engine via probe.mjs), `audit-suite:audit-as-ux-eng`, `audit-suite:audit-as-a11y-eng`, `fairmind-design:wcag-quick-reference` (1.4.1, 1.4.3, 2.5.5, 4.1.3). All invoked; the audit-suite skills' `reviews/*.md` outputs were not written because this task writes only this file.
