# /simplify — reminder kinds, suppliers and the PDF merge

Branch `reminder-kinds-suppliers-pdf-merge`, base 1f398f0. Decisions:
`.superpowers/sdd/2026-12-13-reminder-kinds/simplify-decisions.md`.

## Angles run

Four reviews read `git diff main...HEAD` (lib/, generated files excluded) at 1f398f0: **reuse**,
**simplification**, **efficiency** and **altitude**. Their findings were deduplicated into S1–S15 (apply) and
a skip list. This pass applied S1–S15.

## Applied

| Item | What changed | Commit |
|---|---|---|
| S1 | `VoidSupplierCubit` (`voidInvoice`/`voidPayment` over a private `_run`), registered once, replaces `VoidSupplierInvoiceCubit` and `VoidSupplierPaymentCubit`. The two void sheets share one private `_VoidSupplierFrame` (listener, `isBusy` selector, `PopScope`, danger sheet with no handle, footer) in `void_supplier_sheets.dart`. The two Cubit tests merged into `void_supplier_cubit_test.dart`, run once per call. | c6046fc |
| S2 | `SupplierInvoiceState` holds a `Supplier`; `showSupplierInvoiceSheet(supplier:)` gets `account.supplier`. `SupplierAccount.empty` is the payment Cubit's placeholder. | c6046fc |
| S3 | `Money.isPositive`, used at every supplier "is owed" site; `_Ledger.account()` partitions its invoices in one loop. | c6046fc |
| S4 | `_pay(supplierId, createdAt, source, List<SupplierShare>)` stores the shares' sum; `addPayment` passes `account.split(amount)`. | c6046fc |
| S5 | `ReminderChoices` is chips and day only (no `kind`, `on`, `onToggled`). 03 and 08's sheet draw their own `AppSwitchTile` above it, in an 8 dp column so the spacing is unchanged; the new-reminder screen draws it as is. | 36a4b30 |
| S6 | 03's `_form` reads `state.visits` and `state.remindFrom(saleDay)` once and passes the grade and due day down; the phone field still goes under the last switched-on card, read from that map. | 36a4b30 |
| S7 | `supplier_view.dart` builds the open and paid-off invoice lists through one local `invoices()` helper. | c6046fc |
| S8 | `OilKindText` in `reminder_text.dart` (switch, sheet and next titles, the segment label, the tag, the WhatsApp line and the reminder message); the seven view switches call it. Same keys, same strings. | 36a4b30 |
| S9 | `isBlankPlate` beside `sameCar` (folded with `SearchText`), used by `add()`'s clearing guard, `addReminder`'s own-oil filter and `sameCar`. Behaviour fix: an آجل sale with plate «-» and the switch off no longer clears every car's reminders; a test pins it (and fails on the old guard). `setReminder` deletes through `_deleteReminder`. | 36a4b30 |
| S10 | `confirmSupplierPayment`, `callSupplier`, `voidSupplierInvoice` and `supplierPhone` dropped from both ARBs for `confirmPayment`, `callCustomer`, `voidSaleTitle` and `shopPhone`; regenerated, the three explicit delegates kept. | d688f0d |
| S11 | `kindReminders()` reads `visitsOf` once per reminder's lines. | 36a4b30 |
| S12 | `NewReminderState.preset`, used by `match` and `start()`; the form reads `state.match` once per build. | 36a4b30 |
| S13 | `beforeOpen` adds `reminders_replaced_by`; `app_database_test` checks it. | 36a4b30 |
| S14 | `_minVisitMl` / `_minGearVisitMl` private; restore's v2 case is one `_fromV2(version, name)`. | 36a4b30 |
| S15 | `PhoneField` moves to `lib/core/widgets/` with an optional `label` and `warning`; the new-supplier sheet uses it instead of its hand-rolled field. Its test moved to `test/core/widgets/`, gained a label/no-warning case, and the gallery and `widgets.md` list it. | d688f0d |

`CLAUDE.md` and `.claude/rules/widgets.md` were updated where a moved name made them stale (`VoidSupplierCubit`,
`PhoneField`, `isBlankPlate`, `OilKindText`, the new index, the private visit minimums).

## Skipped

From the decisions file:

- Day-picker button promoted to the kit: touches the pre-existing opening-debt screen and adds a kit widget for
  an existing convention; left for its own change.
- Customer/plate form block shared across 03, opening debt and new reminder, and `selectedId` across all three
  states: reworks two pre-existing screens; out of this diff's scope.
- Supplier allocation/reopen rows unified with debts': the binding supplier design chose its own badges;
  unifying changes the look.
- Shared time/owed comparators, `groupedPounds`: low value, touch pre-existing files.
- Supplier list aggregate query, lazy history lists: follows debts' full-fold precedent; fine at the shop's size.
- `removed_at` soft delete for «شيل»: a schema change with a new live predicate; the current undo path is
  tested both ways.
- One write path for sale-backed and own-oil reminders: a data-source redesign, larger than a cleanup.
- Backup `_olderLayouts` table: one case today; YAGNI.
- Merge lines once in `getInvoice`: the owner asked that the app keep lines separate and only the PDF merge.
- `OilLine` factory / frozen migration heuristics / no feature import in core: ruled earlier (one detection
  rule in the migration and restore); kept.
- `reopenedBy`/`remainingWithout` lifted to core: touches debts' model; architecture.md chose "debts in
  reverse" copies.
- Per-kind behaviour moved onto the `OilKind` enum: the threaded `kind` defaults work and are tested; the
  wording half is S8.

Nothing beyond the decisions file was skipped. Two small visible effects of applying them: the new-supplier
sheet's phone field now shows `PhoneField`'s «01xxxxxxxxx» hint like every other phone field (S15), and a
supplier payment's stored amount is the sum of its shares, which the payment sheet already capped at the
amount owed (S4).

## Result

`flutter test`: 2662 tests, all passed. `flutter analyze`: 205 infos, all environmental
`deprecated_member_use`, none new.
