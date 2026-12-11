# Oil-change reminder: final spec

Owner's choice: A (the estimate at the sale) and B (a list of who is due, later). The shop changes the oil itself, so an invoice with engine oil is the change. Inputs: `judge-ux.md`, `judge-flutter.md`, `contract.md`, `research.md`, `jobs.md`.

## 1. Scores (/40: UX judge for the first six axes, Flutter judge for cost and perf)

| Variant | hier | brand | rtl | a11y | density | jobs | cost | perf | Total |
|---|---|---|---|---|---|---|---|---|---|
| **A** home card + due list | 4 | 5 | 4 | 4 | 4 | 4 | 4 | 4 | **33** |
| B sales-tab segment | 4 | 5 | 4 | 3 | 4 | 4 | 3 | 3 | 30 |
| C by car | 3 | 4 | 4 | 3 | 3 | 3 | 2 | 4 | 26 |
| D morning queue | 4 | 4 | 4 | 4 | 3 | 3 | 3 | 4 | 29 |

Both judges pick **A**. Measured: A has no contrast failure and no target under 44px; B's segment and 08 icons are 40 to 44px; C has three failing pairs and a 9px «ج.م»; D has one failing pair.

## 2. Base and grafts

Base: **A**, a card on home under the two metric tiles (hidden when nobody is due, three rows, a 48px send on each) and a pushed list at `/oil-reminders`. One row per plate.
- From A: plate chip as the row key; status as a word plus an icon, never colour alone; the collapsed «قبل ما نبدأ · N» line with one undoable «ابدأ من النهارده».
- From B: the first-run arithmetic (a few lines that add up, with a reason each); «زوّد رقمه +» inline on the no-phone row; the note «واتساب، مش التطبيق» on the chat state; the exit wording «غيّر خلاص · فكّرني بعدين».
- From C: the words «فات 3.5 من 2.5 شهر» as text, never a gauge. (Judge note: keep it as «بقاله 3 شهور ونص» style, no «فات/اتأخرت».)
- From D: «فكّره بعد 3 · 4 · 6 شهور» on 08 and «غيّر عند حد تاني», both phase 2.
- No in-app composer: WhatsApp's own compose shows the prefilled text and the seller taps send there.

## 3. The finding that changes the plan

A cash sale stores no plate and no phone today (`new_sale_cubit.dart:194-196`; only آجل fills them). So the list would hold only past آجل customers. Phase 2 therefore adds an optional «التليفون والعربية» panel on 03 for a cash sale that holds engine oil. Without it, part B stays small; part A works for everyone.

## 4. What the data rules say (binding, from the contract)

- Estimates are months, never km, always «حوالين». The customer text names a month; the seller's list may show the day.
- Visit = a live sale with 3 to 12 L of engine oil (a 1 L top-up never moves the clock). Engine oil by grade: 5W-30, 10W-40, 20W-50 yes; 75W-90, 80W-90, ATF no; no SAE number (Helix HX7) counts as engine oil.
- Interval by winter number (proposal): 0W/5W 6 months, 10W 4, 15W/20W 3, unknown 4. After two visits on one plate, his own median gap (2 to 8 months) replaces it.
- Window: «قرّب» from 14 days before, «معاده» on the date, «متأخر» to 14 days after, «اتأخر شوية» to 90 days, then «قديم» (collapsed, no send).
- A back-dated invoice whose date has already passed gets no sentence. A voided one never counts.
- Never «اتبعت»: the app knows only that WhatsApp opened («فتحنا واتساب»). A «تراجع» snackbar follows.

## 5. Cross-cutting fixes (every final file)

1. Draw the debt caption with the new sentence (no variant did).
2. Draw 03's phone and plate on a cash sale.
3. No text in success-ink on the success tint (4.47:1); use on-surface or success-ink on the card (5.02).
4. No text under 0.6875rem (11px), «ج.م» included; host chips get a 48px hit area.
5. All targets 48px; each row's send has a name that includes the customer («ابعت لـ خالد منصور»).
6. 1.3x text: the 08 preview stays readable and the message is never cut.
7. The new 08 line is a visible callout above the footer, not a faint 12px sentence.

## 6. Caption (joins the pending caption edit; final wording waits for the owner's pick)

Three lines, no 8-way switch: line 1 as today with «والباقي {remaining}» (no «عليك»); line 2, only when he owes elsewhere, on its own line in bold; line 3, one sentence with the estimate month. One new ARB key appended after the existing captions.

## 7. Phases

| Phase | Scope | Effort |
|---|---|---|
| 1 | Pure estimate module + tests; caption sentence and 08 callout (part A, works for every customer); native `sendText` (+ `wa.me` fallback); `lib/features/reminders` (one read, a HydratedCubit log with a silent `startedOn` cutoff); home card; `/oil-reminders` list with the row sheet and undo | about 2 days |
| 2 | 03's phone and plate on a cash oil sale; «زوّد رقمه» sheet; first-run callout and folded group; urgency chips; the rule screen (constants until then) | about 4 days |
| Not planned | Notifications, nav badge, queue, per-car page, per-sale chips, a setting for the 14-day windows, bulk or automatic sends | |

Architecture notes: reminders imports sales and products; sales never imports reminders; the log is a fourth app-scoped-style cubit (CLAUDE.md names three) and is lost on reinstall.

## 8. Final files and states

| File | States |
|---|---|
| `final-reminder.html` | entry (home), list, exits, no-phone, empty, first-run, sent, reminder-chat |
| `final-sale.html` | 03-cash-panel, 08-after-sale (callout + the chat caption for cash, آجل and owes-elsewhere), rule (phase 2) |

## 9. Open decisions for the owner

1. Is a 3 to 12 L oil sale a change, with 6 / 4 / 3 months by oil grade?
2. Add the phone and plate panel to 03 on cash sales (phase 2)?
3. Is losing the "last reminded" log on reinstall acceptable?
4. The caption's balance line text (pending since the last message).
