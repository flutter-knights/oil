# debts/reminder: final combined design spec

Decision inputs: `judge-ux.md`, `judge-flutter.md`, `iter-{a..d}.md`, `contract.md`, `research.md`.
Name: **«فكّره» (the reminder)**. Base = **B** (triage on 06), with **A's 07 hero** and the shared floor built
first, so B's chip lands on top of A's flow with no rework. Grafts named per element below.
Every hard rule in `_shared/brief.md` applies; `contract.md` wins over every variant's claims.

## Rubric (UX judge: first 6 axes; Flutter judge: cost + perf)

| Variant | Hier | Brand | RTL | A11y | Density | Jobs | Flutter cost | Perf | Total /40 |
|---|---|---|---|---|---|---|---|---|---|
| A, on the customer | 4 | 3 | 5 | 3 | 4 | 3 | 4 | 5 | 31 |
| **B, triage on 06** | 4 | 4 | 5 | 4 | 3 | 4 | 3 | 5 | **32** |
| C, the round | 4 | 4 | 5 | 3 | 3 | 4 | 2 | 4 | 29 |
| D, ageing first | 3 | 3 | 5 | 3 | 3 | 4 | 2 | 4 | 27 |

B wins by one point, and the two judges split: the UX judge picks B (the only one that answers «مين أفكّره؟»
with a countable, explainable filter), the Flutter judge picks A (3–4 days against 5–6). A cannot answer
«مين أفكّره؟» but is a strict subset of B's work, so the combined plan ships A's flow first and adds B's chip
second. That makes the cheaper one phase 1 and the better one phase 2, with nothing built twice.

## 1. Shared floor (every phase needs it, about 2 days)

- **Text-only send.** A `sendText` branch in `MainActivity` beside `sendFile` (`ACTION_SEND text/plain` +
  WhatsApp's `jid`, WhatsApp Business first, then WhatsApp, then the share sheet) and `sendTextOnWhatsapp` beside
  `sendOnWhatsapp`. The send function is a screen parameter, as the scanner and the contact picker are.
- **Reminder log.** `ReminderCubit extends HydratedCubit` holding `customerId → lastRemindedAt`, app-scoped on
  the `BackupCubit` pattern. No table: the schema stays at 1 and Drive copies still restore. Lost on reinstall,
  which is fine for a log of nudges.
- **Due rule.** Pure functions on `Statement` in `debts/model/reminder.dart`: the oldest open invoice is 30+ days
  old **and** nobody reminded in the last 7 days. Days count by calendar date (Egypt's summer time makes a plain
  `Duration` lose a day, so a 30-day debt would read 29). `nextDueAt = max(oldest + 30 d, last + 7 d)`.
- **Message, picked by rule, no tone switch** (C): the first reminder is light; later ones carry the oldest
  invoice's date. Always Arabic, «أهلًا يا {name}» as in the existing captions, the amount, the shop's name, no
  shaming word. An old debt gets its own age line («مديونية قديمة من {date}»). No shop-phone line.
- **Honest recording.** Record when WhatsApp opens; confirm on return with «اتسجّل تذكير {name}» and a
  «تراجع» action. Never «اتبعت»: the app cannot know «إرسال» was pressed.

## 2. 07, the customer (A's hero)

- The app-bar WhatsApp icon moves into the hero as a tonal-green «فكّره» beside «تسجيل دفعة». 07 keeps **one**
  WhatsApp control (A), so there is no pair of green buttons.
- «فكّره» opens the existing «تبعت إيه على واتساب؟» sheet with a new first row **«تذكير بالحساب»**; the PDF rows
  («الفواتير اللي عليه», a row per plate, «كشف حساب كامل») stay below it. The reminder is a text message; the
  PDF is its own row, off by default (drops A's «ابعت الكشف معاها» switch and tone switch).
- Choosing the reminder opens the preview sheet: a message bubble, «افتح واتساب» (green, full width). A debtor
  with no phone sees one line: WhatsApp will open its own contact picker.
- The hero adds «آخر تذكير {day}» beside «آخر دفعة {day}», or «لسه ما اتفكّرش».
- Each open invoice shows its age as a small badge (D).

## 3. 06, the list (B, with A's row line)

- Order stays **by amount** and the hero, search and «مديونية قديمة» stay. Under the search: chips
  **«الكل · محتاجين تذكير (N)»** (B). The third chip «اتفكّروا» is dropped (UX judge): a reminded person just
  shows «اتفكّر امبارح» on their row.
- With the chip on, one rule line: «عدّت **30 يوم**، ومحدش فكّره آخر **7 أيام**» with the numbers in bold (B).
- Every row gets a third line (A): «أقدم فاتورة من 47 يوم» (warning ink only when due) and «اتفكّر امبارح» / «لسه
  ما اتفكّرش», in `AppListTile.meta`. Due is also named in words, never colour alone (WCAG 1.4.1).
- Phase 2 only: a «فكّر» button on due rows. It sits **outside** the tile's tap area (the tile merges its
  semantics), 48px, and opens the same preview sheet (never a one-tap send).
- `due-empty` (B): the rule in plain Egyptian and the next person due: «كراج النور، يوم 16 ديسمبر، بعد 6 أيام».

## 4. Not built now (and why)

- **The round (C):** a new route, a saved half-finished round and guessing «sent» from the app resuming. Later,
  as a thin sequencer over the same preview sheet, if the shop asks.
- **Home card (D):** `HomeCubit` already merges seven streams; «فلوس محتاجة تتلم» waits.
- **Auto, scheduled or bulk sending, a payment link, an InstaPay number, notifications:** impossible without a
  server or a schema change; the contract rules them out.

## 5. Cross-cutting fixes every final must carry

1. «ج.م» at least 11px (A's rows were 7.5px; 9px on its hero), `rem` for text.
2. Green fills on a green-tinted pill reach 4.5:1 (C and D had 4.47:1); text on grey uses the 700 inks.
3. Targets 48px: A's «رتّب بالأقدم» (101×36), tone buttons, the 52×32 switch and the 40px back/call buttons.
4. Snackbar copy «اتسجّل تذكير …» with «تراجع»; the kit's `CustomSnackBar` gets an `action` parameter.
5. Label the new data (last reminded, the due rule) as proposals on the page that shows them.

## 6. Flutter mapping

| Piece | Reuses | New |
|---|---|---|
| 06 rows | `AppListTile.meta`, `DebtorTile`, `CustomBadge` | meta builders in `debt_text.dart` |
| Chips | `ChoiceChips` (count inside the label string) | none |
| 07 hero | `CustomElevatedButton`, `statement_view.dart` | button moves from the app bar |
| Send sheet | `showStatementSendSheet`, `AppListTile` | first row «تذكير بالحساب» |
| Preview sheet | `showAppBottomSheet`, `AppBottomSheet`, `FormFooter(primaryTone: success)` | `reminder_sheet.dart`, a bubble |
| Log, rule | `BackupCubit` pattern, `Statement` | `reminder_cubit.dart`, `reminder_state.dart`, `reminder.dart` |
| Send | `sendOnWhatsapp`, `MainActivity` | `sendText` channel branch |
| Kit | `CustomSnackBar` | `action` parameter (phase 2) |

Effort **M**: phase 1 (the floor + 07's reminder with «آخر تذكير» on 07 and 06) about 2.5 days, phase 2 (06's
chips, rule line, row line, «فكّر» button, empty state) about 2 days. Files: 4 new, about 12 edited, about 12 l10n
keys, tests for the due rule (summer-time edge), the log, `sendText` and its share fallback, and 06/07.

## Still to decide (for the user)

1. Is **30 days** and **7 days** the right rule for this shop? (Fixed in code first, a setting later.)
2. Is the reminder log lost on reinstall acceptable? (Otherwise a table: schema v2, a migration, a restore change.)
3. Ship 07's reminder first, and 06's chip second, or both in one release?
4. Is a message without a shop phone fine, or should Settings' phone be appended when it exists?
