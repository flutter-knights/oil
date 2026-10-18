# Decision — settings/settings

| Variant | Hierarchy | Brand | RTL | A11y | Density | Flutter cost | Perf | Total |
|---|---|---|---|---|---|---|---|---|
| a | 2 | 4 | 4 | 3 | 2 | 3 | 5 | 23 |
| b | 4 | 5 | 5 | 4 | 4 | 5 | 5 | 32 |
| c | 4 | 3 | 4 | 5 | 3 | 2 | 5 | 26 |

UX judge scored hierarchy/brand/rtl/a11y/density; Flutter judge scored flutter_cost/perf.

**Winner:** variant-b

## Justification

B is the highest total (32/35) and both judges recommend it. It is the only variant whose
delivered artifact survives the 1.3× text-scale test with every control visible — A's
flex-column + `overflow:hidden` clips its own restore button, threshold stepper and month-export
group at 1.3× (hard-rule 4 failure), and A also ships a placeholder phone «010 0000 0000»
(rule-8) and a currency box that revives the P2-6 false affordance it claims to fix. C has the
strongest hierarchy on paper but invents a `ScopeExportSheet` drill-in (hard-rule 10) that adds a
tap to every daily export — the opposite of Operate-mode speed — and carries the highest Flutter
cost (a `leadingCards` kit delta + a new `DataSafetyHero`) plus a loud green hero that fights the
blue brand and contradicts the products quiet-when-ok precedent. B is the audit's literal
fix-in-place: it maps 1:1 to the shared kit with zero IA change, zero new router slots and zero
invented surfaces while closing every P1/P2. Its one hard-rule slip — a 44px language segment —
maps to the kit's already-min-48 `CustomSegmentedControl`, so it is cosmetic in Flutter.

**Graft from a runner-up:** take A's reuse of home's `BackupStatusChip` for an at-a-glance
last-backup signal — but only if it does not duplicate the backup card's own status line (A's
mistake was showing «آخر نسخة» twice). Keep B's in-card status; skip the app-bar chip unless the
backup/backup-card decision later wants a glanceable pill here.

**Carry forward (handoff):** P1-1 — decouple the backup and export cards from the `SettingsLoaded`
switch so «استرجاع نسخة» stays reachable during shop/prefs load/error — is the screen's top P1 and
is drawn by none of the three. The router injects both cards as siblings of `SettingsView`, so this
is achievable at wiring time. The backup pending-badge copy and export caption are provisional
until backup/backup-card and export/export-card are judged; settings owns only their placement and
order, where B's audit order (shop → prefs → backup → export) is the safe, on-architecture choice.

## Flutter mapping (winner)

Paths under `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib`. Kit widgets under
`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets`.

Widget tree:

```
AppScaffold(title: «الإعدادات»)
  ListView
    DividedList
      AppListTile(                       // shop identity → showShopSheet
        title: «بيانات المحل»,
        badge: CustomBadge(info, «على الفاتورة»),
        subtitle: name · grouped phone (bdi, dir=ltr, nowrap),
        meta: shopAddress,               // P1-2 third line
        showChevron: true (mirrored → chevron-right in RTL))
    DividedList
      AppListTile(title: «اللغة», trailing: CustomSegmentedControl[العربية | English])
      AppListTile(title: «العملة», subtitle: «جنيه مصري · ج.م», onTap: null)  // read-only, no chevron (P2-6)
      AppListTile(title: «حد النقص الافتراضي», meta: hint, trailing: QuantityStepper(size: 32))  // P2-3
    backup_card    // router-injected via SettingsView(extraCards:)
    export_card    // router-injected, scope-grouped inline buttons «النهارده» / «الشهر ده»
```

Kit widgets to reuse (as-is):
- `core/widgets/app_scaffold.dart` — `AppScaffold`
- `core/widgets/divided_list.dart` — `DividedList`
- `core/widgets/app_list_tile.dart` — `AppListTile` (`badge:` / `meta:` already support this)
- `core/widgets/custom_segmented_control.dart` — `CustomSegmentedControl` (already min-48 hit area)
- `core/widgets/quantity_stepper.dart` — `QuantityStepper`
- `core/widgets/custom_badge.dart` — `CustomBadge` (info tone for «على الفاتورة» and backup pending line)
- `core/widgets/custom_elevated_button.dart` — `CustomElevatedButton` (نسخ دلوقتي tonal / استرجاع نسخة ghost)
- `core/widgets/section_card.dart` — via `DividedList`

Feature wiring:
- `features/settings/view/settings_view.dart` — `SettingsView(extraCards:)` keeps backup then export
  after the preferences card (no `leadingCards`, no reorder).
- `features/backup/view/widgets/backup_card.dart` and `features/export/view/widgets/export_card.dart`
  own their internal rows — not re-specced here; judged under their own screens.
- `app/widgets/main_nav_scaffold.dart` — 5-tab shell, settings active.

New shared component:
- `QuantityStepper` gains a `size` param (default 28 → 32) to satisfy P2-3. Already contemplated by
  the products decision; no other new component.

Copy / handoff:
- Group phone must use U+00A0 no-break spaces in `AppFormat` so `Text` cannot break mid-number at 1.3×.
- New ARB strings proposed by B (owner sign-off): backup pending badge «في تغييرات لسه ما اتنسختش»,
  export caption «كل زر بيعمل ملف Excel ويفتح المشاركة», unlinked relabel «اربط Google Drive».

No `--p-*` proposals required for the settings screen itself beyond the stepper `size` param.

**Estimated effort:** S
