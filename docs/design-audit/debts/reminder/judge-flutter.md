# Payment reminder: Flutter-implementation judgement

Code read: main `deaf33d` (`oil/lib`, `MainActivity.kt`, rules). Skills invoked: `flutter-build-responsive-layout`,
`flutter-apply-architecture-best-practices`, `design:design-handoff`, `flutter-skills:flutter-screen` (Riverpod template,
adapted to Cubit + GetIt + `_page`), `ponytail` (full). Renders: the 4 `--sheet.png` only (4 image reads).

## Scores (my view; the UX judge owns the first six)

| | hierarchy | brand | rtl | a11y | density | jobs_fit | flutter_cost | perf | effort |
|---|---|---|---|---|---|---|---|---|---|
| A 07 first | 4 | 5 | 5 | 4 | 4 | 3 | **4** | **5** | M, 3–4 d |
| B triage 06 | 4 | 4 | 5 | 3 | 3 | 4 | 3 | 5 | M, 5–6 d |
| C the round | 4 | 4 | 5 | 4 | 3 | 4 | 2 | 4 | L, 8 d |
| D ageing | 3 | 4 | 5 | 3 | 3 | 4 | 2 | 4 | L, 7–8 d |

## What every variant needs (shared floor, about 2 d)

| Piece | Exists? | Cost |
|---|---|---|
| Text-only send | **No.** `sendFile` only | `"sendText"` branch in `MainActivity` (`ACTION_SEND text/plain` + `jid`, w4b then whatsapp, about 12 lines), `sendTextOnWhatsapp` beside `sendOnWhatsapp` with the `SharePlus` text fallback. Pick this over `wa.me` + `launchExternalUri`: `wa.me` loses the Business-first order, can bounce through the browser, and is a second WhatsApp path to keep in step |
| Reminder log | **No** | `ReminderCubit extends HydratedCubit<ReminderState>` (`Map<int, DateTime>`), the `BackupCubit` precedent: lazy singleton + `dispose`, `BlocProvider.value` in `OilApp`, `storagePrefix`, `fromJson` drops bad entries and anything over 60 days. **No Drift table** (schema v1, restore's column check, broken Drive copies) |
| Due rule | **No** | Pure functions in `debts/model/reminder.dart` on `Statement`: `oldestAgeDays(today)` from `open.first.createdAt` (`open` is oldest first from `_ledger()`'s order), `isDue(today, lastRemindedAt)` (30 d / 7 d constants). Not in a Cubit, not a use case |
| Message | Partly (`StatementText.whatsappMessage`) | `reminderMessage(ar, shop, today, {dated})` in `debt_text.dart`, `lookupAppLocalizations(ar)`, `AppFormat.isolate`, never `pdfText` |
| Icons | No `bell`, `clock` | Two `AppIcons` entries (Lucide) |
| l10n | `invoiceCount`-style plurals exist | Age plural with all six categories, «آخر تذكير {day}» through `relativeDay` (no plural), 2–3 message keys, sheet copy. About 12 keys × ar/en |

## Per-variant mapping (beyond the floor)

**A, 07 first: everything maps to the kit; no new route, no kit change.**
- 06 row facts → `AppListTile.meta` (already a `Widget` slot): a `Wrap` of icon + `TS.regular12` (warning ink when due). The «رتّب بالأقدم» caption button → `CustomElevatedButton(variant: text, size: compact)` plus `DebtsCubit.sortByAge(bool)`, a comparator on `open.first.createdAt`. Due → `CalloutPanel(tone: warning)`.
- 07 → the app-bar `CustomIconButton(whatsapp)` moves into the hero as a tonal success `CustomElevatedButton` beside «تسجيل دفعة», so 07 keeps **one** WhatsApp control. `showStatementSendSheet` gains a first `AppListTile` «تذكير بالحساب» (`StatementChoice` + `remind`).
- Composer → `showAppBottomSheet` + `AppBottomSheet(icon: whatsapp, tone: success)`, a bubble `Container` (`AppTone.success.container`), `FormFooter(primaryTone: success)`. The tone `CustomSegmentedControl` exists. The attach **`Switch`** would be the second feature's switch, so `widgets.md` requires a kit switch: drop it (fix 3).
- New: 1 sheet, 0 Cubits beyond the floor (the sheet needs no async state, like `showStatementSendSheet`).

**B, triage: three kit changes.**
- Chips with a count pill → a `ChoiceChips` change (a count inside the label String costs nothing).
- The «فكّر» button stacked under the amount sits **inside** `AppListTile`'s `InkWell` + `MergeSemantics`: two actions merged into one node. Needs a kit action slot outside the merge, or a feature-local row.
- Snackbar «تراجع» → `CustomSnackBar` has no action: kit change + gallery + test.
- `DebtsCubit` gains a filter, the log fed through a `BlocListener<ReminderCubit>`, a clock, a "sticky" due snapshot (reminded rows stay put) and `nextDueAt` for the empty state.
- 07 keeps two green controls.

**C, the round: the most new code, the most moving parts.**
- New route `/reminder-round` (`AppRoutes`, `_page`, `BlocProvider`) and `ReminderRoundCubit` with a **hydrated** queue (`ids`, statuses, index) so a round resumes.
- Return from WhatsApp → `AppLifecycleListener(onResume:)` (precedent: `sales_view.dart`) plus an `awaitingReturn` flag, so a notification shade or a share-sheet fallback is not counted as sent.
- Each card re-reads live statements: a debtor can pay off mid-round. Queue pills → `Wrap` of `CustomBadge`; `LinearProgressIndicator`; summary → `MetricTile(tinted)` ×2 + `DividedList`; undo line → `CalloutPanel(success)` + text button.
- Plus a 07 inline card (a third reminder surface, invoices pushed down) and the 06 entry `CalloutPanel`. About 30 strings.

**D, ageing: touches the riskiest Cubit.**
- 06 → `CustomSegmentedControl` (exists), three `DividedList(header:)` groups with count + total, and a per-row `CustomIconButton` whose soft-vs-plain tint is the only due signal (WCAG 1.4.1). It is nested in the row like B's button.
- 07 → hero strip + `CustomBadge` age on `DeferredInvoiceCard`.
- Composer → segment + the same `Switch` problem.
- Home → merges into `TopDebtorsCard` with a segment and needs **all** debtors plus the log. `HomeState` keeps only `topDebtors` (take 3), so `HomeCubit` (7 streams, midnight/new-month swaps) gains an 8th input or the view filters. Most regression risk of any variant.

## best_parts (implementation view)

- A: the one WhatsApp control merged through the existing send sheet; row facts in `AppListTile.meta`; a due sort that is a comparator, not a filter state.
- B: `nextDueAt = max(oldest + 30 d, last + 7 d)`, pure and cheap, a good empty-state line; the plain rule copy.
- C: the draft picked by rule (first reminder light, later dated), with no tone control; phoneless debtors last; an honest undo.
- D: the per-invoice age `CustomBadge` on 07 (one line in `DeferredInvoiceCard`); a home card that stays the same height.

## cross_cutting_fixes

1. Count days on calendar dates: `DateTime.utc(y,m,d).difference(...).inDays`. A local `difference` across Egypt's late-October DST end drops a day: 30 reads 29 (the `ProfitPeriod` rule).
2. Log the reminder only when `sendText` returns true (WhatsApp opened). Never on the share fallback. Word it «اتسجل تذكير …», not A's «اتبعت التذكير», which the app cannot know.
3. Drop the attach switch (A, D). On 07 the send sheet's PDF rows already carry «كشف حساب», whose caption is itself a reminder. Drop the tone segment too and take C's rule-picked draft. That removes a kit switch, a control and 2 keys.
4. Drop the «كلّمنا على {phone}» ending (C). The message comes from the shop's own WhatsApp, and «one key, one sentence» would double the message keys.
5. No button inside a tappable `AppListTile` (B, D). Put the action beside the tile in a `Row`, or add a kit slot. Due is never a colour alone.
6. `DebtsCubit` gets a `now` and `refreshDay()` on resume (`SalesCubit` precedent), or «من 29 يوم» goes stale past midnight.
7. An old debt (`isOpening`) gets its own age and dated-message wording («مديونية قديمة من …», «حسابك القديم من …»).
8. Keep the platform call injectable: `StatementView({this.sendText = sendTextOnWhatsapp})`, like `scan`/`pickPhone`. Tests pass a fake.

## recommend_base: **A**

Cheapest complete answer (cost 4, perf 5), with no route, no kit change after fix 3, and no `HomeCubit` change. It has the only clean
WhatsApp merge on 07. Its weak job (4, a round) is the one that needs the most code (C) and the least frequency (month end). B's
row button and C's round can be layered on later without rework, because the floor (`sendText`, `ReminderCubit`, `isDue`) is shared.

### Widget tree (A + fixes)

```
DebtsView (debts_view.dart)  AppLifecycleListener(onResume: DebtsCubit.refreshDay)
└ _Debtors: SectionCard hero · AppSearchBar
  ├ Wrap[ Text(debtsOrder | debtsOrderAge), CustomElevatedButton.text(sortByAge toggle) ]
  ├ if sortedByAge: _DueCallout  context.watch<ReminderCubit>  → CalloutPanel(warning|success, title: dueCount plural)
  └ DividedList[ DebtorTile(statement, today, lastRemindedAt: context.select<ReminderCubit,DateTime?>) ]
      └ AppListTile(meta: Wrap[ _Fact(clock, ageText, warning if due), _Fact(bell, «اتفكّر {relativeDay}») ])
StatementView (statement_view.dart)  actions: [call only]
└ SectionCard hero: …, Text(lastReminded | notRemindedYet),
  Row[ Expanded(CustomElevatedButton xl «تسجيل دفعة»), Expanded(CustomElevatedButton.tonal success whatsapp «فكّره» | «واتساب» at 0) ]
  → showStatementSendSheet(+ remind row) → showReminderSheet → sendText → ReminderCubit.reminded(id) → CustomSnackBar.showSuccess
showReminderSheet (view/widgets/reminder_sheet.dart): AppBottomSheet(title, subtitle: name · isolate(phone), icon whatsapp, tone success)
  ├ if phone == null: CalloutPanel(neutral, noPhone copy)
  ├ bubble Container(success.container, AppRadii.card) Text(reminderMessage)
  └ FormFooter(primaryTone: success, primaryIcon: whatsapp, primaryLabel «افتح واتساب», caption: hint) → pop(true)
```

**New:** `debts/model/reminder.dart`, `debts/view_model/reminder_cubit.dart` + `reminder_state.dart`, `debts/view/widgets/reminder_sheet.dart`.
**Edited:** `MainActivity.kt` (`sendText`), `whatsapp_sending.dart`, `debt_text.dart`, `debtor_tile.dart`, `debts_view.dart`,
`debts_cubit.dart`/`debts_state.dart` (`sortByAge`, `today`), `statement_view.dart`, `statement_send_sheet.dart`, `debts_di.dart`,
`app/app.dart` (provider), `app_icons.dart`, `app_ar.arb`/`app_en.arb` + `gen/`, CLAUDE.md + `architecture.md` (the 4th app-scoped Cubit).
**Data:** none in Drift; hydrated `customerId → lastRemindedAt`, lost on reinstall (fine for a nudge log).

**Tests:**
- `reminder_test.dart`: 29/30 days, the 7-day quiet, a DST crossing, an old debt at midnight, empty `open`.
- `reminder_cubit_test.dart`: round-trip, bad JSON, the 60-day prune.
- `whatsapp_sending_test.dart`: `sendText` args, `jid` null, `PlatformException` → share.
- `debtor_tile_test.dart`: meta lines.
- `debts_view_test.dart`: the sort toggle, the callout count, the all-reminded callout.
- `statement_view_test.dart`: فكّره → sheet → composer → fake `sendText` gets the Arabic text in the English UI, the log updates, the snackbar shows.
- The age plural at 0, 1, 2, 3, 11 and 100.

**Phasing:**
1. 07 reminder (floor + composer + «آخر تذكير» on 07 and the 06 meta), about 2.5 d: jobs 1, 3, 5.
2. 06 age line, «رتّب بالأقدم» and the due callout, about 1 d: job 2.
3. Later, only on request: B's row «فكّر» (kit action slot), C's round, D's home card. A setting for N, InstaPay (both need a schema change) and notifications (new dependency + permission) stay out.
