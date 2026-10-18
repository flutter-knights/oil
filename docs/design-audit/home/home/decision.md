# Decision — home/home (الرئيسية, tab 1)

## Rubric

| variant | hierarchy | brand | RTL | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| **a** «لوحة اليوم» | 5 | 5 | 5 | 4 | 5 | 4 | 4 | **32** |
| **b** «نفس الشكل، مظبوط» | 4 | 5 | 5 | 4 | 4 | 5 | 5 | **32** |
| **c** «محتاج منك» | 3 | 4 | 5 | 4 | 4 | 2 | 4 | **26** |

(hierarchy/brand/RTL/a11y/density = UX judge; flutter_cost/perf = Flutter judge. Judges' review skills: design:design-critique, design:accessibility-review.)

**Winner:** variant-a

## Justification

A and B tie at 32; both judges break the tie for A on the audit's worst finding, P1-3 (text scale breaks the metric money). `money_text.dart` builds `MoneyText` as a `Row(mainAxisSize.min)` with no wrap, so B's sales-§9 FittedBox-removal flag does **not** save it: a 6–7-digit receivables total at 1.3× RenderFlex-overflows the ~150dp half-width `MetricTile` — B's own 1.3× render shows «ج.م» dropping to its own line under «12,400». A sidesteps this structurally by putting the debt figure in a full-width `DividedList` row where the money frame has horizontal room (verified intact at 1.3×), the same way debts §3 `TotalHeroHeader` ships its money. So A's one deviation from the shared kit (day metrics as full-width rows, not `MetricTile`) is exactly the audit-proven exception the brief permits. A also matches products §1 `StockPill` anatomy most faithfully (number + state word in the pill; B drops the word, C inverts it), keeps both KPIs prominent, and is the densest — the brief's Operate-mode priority.

**Graft from a runner-up:** adopt C's backup-pending gate for the hero chip. A's `BackupStatusChip` flips to warning ink on `pending`, but bare `pending` is true after every sale all day, so the chip would sit amber constantly. C's rule fixes it: warn only when `linked && pending && lastBackupAt < today`. Also carry B's confirmed AA fixes (no opacity on white/red700 ink; all-clear as a plain white card + `--c-outline-variant` border, not a green tint).

## Flutter mapping (winner A) — effort M

Widget tree:

```
Scaffold
└ Column
  ├ HomeHeader                       // one-line hero: Wrap(shop name + date) + trailing white BackupStatusChip
  └ Expanded > SafeArea > switch(state) {
      HomeLoading → Center(CircularProgressIndicator)
      HomeError   → ScrollableCenter(CustomErrorView, onRetry: load)
      HomeLoaded  → CustomScrollView slivers:
        ├ SliverToBoxAdapter(SectionCard > DividedList[
        │    AppListTile(leading tinted Icon(AppIcons.debts), title homeDebts «إجمالي الديون»,
        │       meta homeDebtors «على 5 عملاء», trailing MoneyText(debt, md, tone: danger),
        │       onTap → go(debtsPath), showChevron: true),
        │    AppListTile(leading Icon(AppIcons.customers), title homeCustomers,
        │       meta «اشتروا الشهر ده», trailing Text(AppFormat grouped customers),
        │       onTap: null, showChevron: false) ])
        ├ SliverToBoxAdapter(SectionHeader «قرب يخلص», trailing count badge)
        └ lowStock.isNotEmpty
            ? SliverList(runningLow() → _LowStockRow)   // negatives first
            : SliverToBoxAdapter(all-clear success row «كله تمام»)
    }
```

Kit to reuse (paths under `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets`):
- `section_card.dart`, `divided_list.dart`, `app_list_tile.dart` (leading/trailing/onTap/showChevron/MergeSemantics built in)
- `money_text.dart` (debt figure, `MoneySize.md`, `tone: danger`)
- `section_header.dart` (+ small additive trailing count-badge slot)
- `custom_badge.dart` (outline «الحد {n}» chip)
- `custom_empty_view.dart`, `custom_error_view.dart`, `scrollable_center.dart`, `custom_bottom_nav_bar.dart`
- reuse as-is: `lib/features/home/view/widgets/home_header.dart`

New / changed:
- Promote **`StockPill`** and **`StatusRail`** from sales feature-local into `lib/core/widgets/` (audit #12: neither exists in `lib/` yet — new build, shared by all variants). `StockPill` needs a solid-danger negative state (as `lib/features/home/view/widgets/low_stock_card.dart` already renders).
- **`lib/features/home/view/widgets/backup_status_chip.dart`** — white-fill + warning-ink, but gate the warning behind `linked && pending && lastBackupAt < today` (grafted from C) so it is not amber after every sale.
- Feature-local `_LowStockRow` (`AppListTile` + `StockPill` + outline «الحد n» + danger `StatusRail` on negatives only) and the all-clear success row, in `lib/features/home/view/widgets/`.
- Rebuild `_HomeBody` as a `CustomScrollView`; implement the 4px rail as a `BorderDirectional` start border (not a per-row `IntrinsicHeight` flex child) and render low-stock via `SliverList`.
- `SectionHeader` gains a trailing count-badge slot (small additive change).

`HomeCubit` unchanged. Low-stock list is uncapped → `SliverList`/`ListView.builder`, never a `Column` in a `SingleChildScrollView`.

`--p-*` proposals: none needed (all colours from the fixed `--c-*` system).

New ARB (owner sign-off):
- `homeBoughtThisMonth` «اشتروا الشهر ده» (customers caption; `watchMonthCustomers` = bought, not new)
- `homeEmptyBody` «ضيف أول منتج وابدأ تسجّل المخزون والبيع.»
- `homeAllClear` «كله تمام» / `homeAllClearSub` «مفيش حاجة قربت تخلص»
- **Confirm the debt label:** A uses `debtsTotal` «إجمالي الديون» (unifies the noun with debts §3 `TotalHeroHeader` / nav «المديونيات») over the task-quoted «الديون المستحقة». Deliberate deviation per audit P2-5 — confirm with owner.

Document for the shared kit: home renders day metrics as **full-width rows**, not `MetricTile`, because the half-width tile is unsuitable for the money frame at 1.3× scale. Sales/debts tiles (full/appropriate width) are unaffected.

**Estimated effort: M.**
