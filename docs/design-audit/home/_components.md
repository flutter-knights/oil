# Home — components across the winner

Components in the one home winner (home-A «لوحة اليوم»). Reuse is marked **"same as products §N"**
/ **"same as sales §N"** / **"same as debts §N"** against the sibling component files. Home owns no
data and no new structural kit — its delta is **two feature-local rewrites, two feature-local
extensions, two core promotions already flagged by sales (StockPill, StatusRail), and two small
additive core touches new from home (the StockPill `solid` bool, the SectionHeader trailing slot)**. All paths under
`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib`.

---

## 1. StockPill — stock signal — **same as products §1 / sales §1 (+ solid-negative delta)**
- **Purpose:** the loudest signal on a low-stock row — the number is the hero.
- **Anatomy:** compact pill, number + state word **inside** it in every state; «قرب يخلص · جركنين» (low), «سالب 2 لتر · راجع العدّ» (negative), unit size-aware (`countsBottles`, products §8).
- **States:** `low` (soft `danger.container` fill), `negative` (**solid** `danger.solid` fill — home delta), `ok` (no pill). Never amber; shortage = `danger` (directions; products §1).
- **Tokens:** low → `--c-danger-container` fill + `danger.onContainer` ink (**red700** = products' `--c-danger-ink`, app_tone.dart:55); negative(solid) → `danger.solid` red600 + `onSolid` white.
- **Replaces/extends:** **promote to `lib/core/widgets/stock_pill.dart`** (sales §1 already calls this; home is a consumer — not yet in `lib/`). Add a **`solid` bool** (default false): home negative passes `solid:true`; products/sales negative stay container. Content unified to number+word inside the pill in all fills (conflict #3).
- **Used by:** home `_LowStockRow`; products rows; sales line-sheet / `SaleLineCard`.

## 2. StatusRail — 4px leading health rail — **same as sales §2 (promote to core)**
- **Purpose:** encode row health in colour before a word is read.
- **Anatomy:** 4px full-height leading rail on `AppListTile`, as a `BorderDirectional` start border (home decision pins this over sales §2's `IntrinsicHeight` option); quiet when nothing to flag.
- **States/tone:** home = `danger`, drawn **only on `isNegative` rows** (every home low-stock row is already low, so the rail escalates true negatives only — directions, debts C4). Matches products' danger tone for the stock domain.
- **Tokens:** `--c-danger-ink`.
- **Replaces/extends:** **promote to `lib/core/widgets/`** (sales §2 first flags this; products/sales/debts/home share one rail mechanism — debts' grey `QuietRail` stays a separate widget, never danger).
- **Used by:** home `_LowStockRow` (negatives); products rows; sales ledger rows.

## 3. CustomBadge — outline «الحد {n}» chip — **same as products §2 (outline variant)**
- **Purpose:** quiet threshold chip that steps back behind the stock colour.
- **Anatomy:** outlined chip, `1px --c-outline-variant`, no fill, `onSurfaceVariant` text; label size-aware (جركن↔عبوة).
- **States:** single resting state.
- **Tokens:** `--c-outline-variant`, `--c-on-surface-variant`.
- **Reuses as-is:** `lib/core/widgets/custom_badge.dart` (outline variant products added). No new variant.
- **Used by:** home `_LowStockRow`.

## 4. MetricLedger (day-metric rows) — **composition, replaces home's `MetricTile` usage**
- **Purpose:** the day's two figures as full-width ruled rows — the audit-proven fix for the money frame at 1.3× (conflict #1).
- **Anatomy:** `SectionCard` → `DividedList` of two `AppListTile`s: **debt row** (leading tinted `AppIcons.debts`, title «إجمالي الديون», meta «على {n} عملاء», trailing `MoneyText` md `tone:danger`, `onTap → go(debtsPath)`, `showChevron:true`); **customers row** (leading `AppIcons.customers`, title «العملاء», meta «اشتروا الشهر ده», trailing `Text(AppFormat`-grouped count), no tap, no chevron).
- **States:** populated; zero-debt → «مفيش ديون» quiet (no red 0). One TalkBack stop per row (`AppListTile` `MergeSemantics`).
- **Tokens:** `--c-danger-ink` (debt money), `--c-on-surface-variant` (meta), `--c-outline-variant` (rule).
- **Replaces/extends:** **not a new widget** — composition of `section_card.dart` + `divided_list.dart` + `app_list_tile.dart` + `money_text.dart`. Replaces the `MetricTile` pair in `features/home/view/home_view.dart`. Mirrors debts §3 `TotalHeroHeader` money-in-a-full-width-surface.
- **Used by:** home/home body (top).

## 5. SectionCard — **same as products §7**
- **Purpose:** wraps the metric ledger.
- **Reused as-is:** `lib/core/widgets/section_card.dart`.
- **Used by:** home (metric ledger).

## 6. DividedList + AppListTile — **same as products / sales / debts**
- **Purpose:** ruled two-row metric ledger; base of `_LowStockRow`.
- **Reused as-is:** `lib/core/widgets/divided_list.dart`, `app_list_tile.dart` (leading/trailing/onTap/showChevron/MergeSemantics built in).
- **Used by:** home metric ledger (DividedList); `_LowStockRow` (AppListTile). Low-stock list is uncapped → a `SliverList` of rows, not a `Column` in a scroll view.

## 7. MoneyText — the money frame — **same as products / debts §15**
- **Purpose:** the debt figure — number then «ج.م» half-size SemiBold, Latin digits, grouped.
- **Reused as-is:** `lib/core/widgets/money_text.dart`. Tier here: `MoneySize.md`, `tone:danger`.
- **Used by:** home metric ledger (debt row).

## 8. SectionHeader — «قرب يخلص» + count badge — **same as products §7 / debts §8 (+ trailing slot)**
- **Purpose:** label the low-stock section with a live count.
- **Anatomy:** hairline-ruled label over the low-stock `SliverList`, with a **trailing count-badge slot** (the running-low count).
- **Tokens:** `--c-on-surface-variant`, `--c-outline-variant` rule.
- **Extends:** `lib/core/widgets/section_header.dart` — add an **optional trailing slot** (additive, backward-compatible; nothing else passes it). Placement over a list = same as debts §8.
- **Used by:** home low-stock section. (Open question 4: core vs feature-local.)

## 9. HomeHeader — the blue hero (feature-local, extended)
- **Purpose:** root-tab hero: shop name, today's date, backup chip.
- **Anatomy:** `ColoredBox(primary)` → `SafeArea` → a `Wrap`: shop name + `AppFormat.date` on the first run, the white `BackupStatusChip` wrapping to a second run at the start.
- **States:** single; chip present only when `lastBackupAt != null`.
- **Tokens:** `--c-primary` fill, `--c-on-primary` text.
- **Extends:** `lib/features/home/view/widgets/home_header.dart` — current code puts name+chip on the first run with the date below; winner A re-flows it (date up beside the name, chip below) — small layout change, not reuse-as-is. Home-only (no sibling has a hero — conflict #6).
- **Used by:** home/home.

## 10. BackupStatusChip — last-backup pill (feature-local, extended)
- **Purpose:** show the last backup; flag a stale one.
- **Anatomy:** pill in the hero; **white/surface fill (or white 1px boundary)** so it does not merge with the blue600 hero (audit P2-11).
- **States:** normal (neutral ink) / **pending-stale** (warning ink = amber700, which passes only on white), gated behind **`linked && pending && lastBackupAt < today`** (grafted from variant C so it is not amber after every sale).
- **Tokens:** `--c-surface` / white fill; `--c-warning-ink` (amber700) for the stale state.
- **Extends:** `lib/features/home/view/widgets/backup_status_chip.dart`. Home-only.
- **Used by:** home `HomeHeader`.

## 11. _LowStockRow — the low-stock ledger row (feature-local, new)
- **Purpose:** one running-low product as a dense ledger row.
- **Anatomy:** `AppListTile` → `StockPill` (§1, soft low / solid negative) + outline «الحد {n}» `CustomBadge` (§3) + **danger `StatusRail` on negatives only** (§2). No card chrome. No row→detail tap (no such screen — scope guard).
- **States:** low / negative (solid pill + rail). Negatives first (`runningLow()` orders them).
- **Tokens:** `--c-danger-container`/`--c-danger-ink` (low), `danger.solid`/white (negative), `--c-outline-variant` (rule + chip).
- **Replaces:** `lib/features/home/view/widgets/low_stock_card.dart`. **Mirrors the products `product_tile.dart` → `_ProductRow` rewrite** — same approach, home payload.
- **Used by:** home low-stock `SliverList`.

## 12. AllClearRow — healthy all-clear (feature-local, new)
- **Purpose:** quiet "nothing needs you" state when nothing is low (healthy shop).
- **Anatomy:** plain **white card + `--c-outline-variant` border — never a green tint** — success «كله تمام» / «مفيش حاجة قربت تخلص».
- **States:** shown when the low-stock list is empty but the shop is not fresh.
- **Tokens:** `--c-card`, `--c-outline-variant`, `--c-on-surface-variant` (text); success read via copy, not a fill (group discipline — debts §3 «خالص الحساب»).
- **Replaces/extends:** feature-local in `lib/features/home/view/widgets/`.
- **Used by:** home body (healthy state).

## 13. Empty / loading / error — **same as products / sales §16 / debts §16**
- **Anatomy:** `CustomEmptyView` (fresh shop, split off a cheap `isEmpty` flag → `/new-product`); kit `CircularProgressIndicator` (**no skeleton**, products conflict #7); `CustomErrorView` + retry via `ScrollableCenter` (`onRetry: load`).
- **Reused as-is:** `lib/core/widgets/custom_empty_view.dart`, `custom_error_view.dart`, `scrollable_center.dart`.
- **Used by:** home (fresh / loading / error).

## 14. CustomBottomNavBar — the 5-tab shell — **same as all**
- **Reused as-is:** `lib/core/widgets/custom_bottom_nav_bar.dart`.
- **Used by:** home (shell).

## 15. AppIcons entries — **reuse, no new glyph**
- **Reuse:** `AppIcons.debts` (debt row leading), `AppIcons.customers` (customers row leading) — already in `lib/app/theme/app_icons.dart`. No Lucide glyph added by home.

---

## Core kit deltas home implies (all additive, none structural)
- **Promote `StockPill` + `StatusRail` to `lib/core/widgets/`** — already flagged by sales §1/§2; home is a consumer. `StockPill` gains a **`solid` bool** for the negative state (conflict #3); `StatusRail` ships as a `BorderDirectional` start border.
- **`section_header.dart`** — optional **trailing count-badge slot** (§8; open question 4).
- Record for the shared kit: **`MetricTile` is sales-only after the redesign** — home and debts both drop it; keep the §9 FittedBox flag for sales (summary conflict #2).

## Feature-local rewrites / deletions
- **Replace** `features/home/view/widgets/low_stock_card.dart` → `_LowStockRow` (§11) + `AllClearRow` (§12).
- **Extend** `backup_status_chip.dart` (§10: white fill + gated warning) and `home_header.dart` (§9: one-line layout).
- **Rebuild** `_HomeBody` as a `CustomScrollView` (uncapped low-stock → `SliverList`); **remove** the `MetricTile` pair in `home_view.dart` (→ MetricLedger §4). `HomeCubit` unchanged. **Drop «عرض الكل»** (dead-ends — audit P1-1).

## Reused unchanged (same as products / siblings)
`section_card.dart`, `divided_list.dart`, `app_list_tile.dart`, `money_text.dart`,
`custom_badge.dart` (outline, from products §2), `custom_empty_view.dart`, `custom_error_view.dart`,
`scrollable_center.dart`, `custom_bottom_nav_bar.dart`.
