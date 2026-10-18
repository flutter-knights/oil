# settings-hub — group summary

Consistency pass over the seven winners of the settings leaf hub and the backup + export cards and
sheets it hosts. Skills: `design:design-system`, `design:design-critique`.

Anchor = **products** (first group consolidated); **sales** and **debts** are also consolidated, so
reuse is checked against all three (`../../products/_components.md`, `../../sales/_components.md`,
`../../debts/_components.md`) and **home** (`../../home/_components.md`, which owns the backup pill).
Brand fixed, light-only: families differ by IA + interaction, never colour/font.

## Winners

| surface | winner | family | score | effort |
|---|---|---|---|---|
| settings/settings | b | «نفس الشكل، مظبوط» (conservative) | 32/35 | S |
| settings/shop-sheet | b | «نفس الشكل، مظبوط» (conservative) | 30/35 | S |
| backup/backup-card | b | «نفس الشكل، مظبوط» (conservative) | 30/35 | S |
| backup/backup-copies-sheet | a | «لوحة واحدة» (dense) | 34/35 | S |
| backup/restore-confirm-sheet | a | «لوحة واحدة» (dense) | 33/35 | S |
| backup/found-copies-sheet | a | «لوحة واحدة» (dense) | 32/35 | M |
| export/export-card | a | «لوحة واحدة» (dense) | 31/35 | S |

The group mixes families — **B** for the hub surfaces (the two settings screens + the backup card
that lives *in* the hub) and **A** for the three backup sheets + the export card. This is coherent
for the same reason products mixes A/B: the surfaces share the **kit**, not a family. The hub is a
`DividedList` of `AppListTile`s + router-injected `SectionCard`s; the sheets are
`AppBottomSheet + FormFooter`. They meet only at shared kit pieces (AppBottomSheet, FormFooter,
CustomBadge, SectionCard, CustomElevatedButton), reconciled below. settings reads **no** feature;
the router injects the backup and export cards into `SettingsView(extraCards:)` (backup then export,
after the preferences card), so a B host carries an A export card with no import coupling.

## Conflicts + resolutions

| # | conflict | resolution |
|---|---|---|
| 1 | **Four A-winners drawn over the rejected settings-A host.** backup-copies, restore-confirm, found-copies and export all sit on the settings-A frame — solid-blue app-bar `BackupStatusChip`, placeholder phone «010 0000 0000», boxed currency row, framed stepper — which **settings-b rejected**. Two renders show the app-bar chip reassuring «آخر نسخة 2:14 م» while the card beneath says «في تغييرات لسه ما اتنسختش»: the exact P1#2 bug backup-card exists to kill. *(= products conflict #1.)* | The sheets and cards are **family-agnostic**; re-host all four on **settings-b**. The renders are illustrative only — **no variant file is edited**. On settings-b the app-bar chip is dropped (its own decision), so nothing reassures while the card says pending. |
| 2 | **Destructive-footer mechanism split.** restore-confirm ships a plain side-by-side `FormFooter(primaryTone: danger)` (danger **is** the primary). found-copies needs the **safe** action dominant (danger on the secondary) and its ~27-char verb «انسخ الموبايل ده بدل الأقدم» won't sit beside «استرجاع نسخة» at 1.3×, so its decision grafts a **stacked** footer — justified as "shared with restore-confirm," which is false (restore-confirm **dropped** stacked). | One footer vocabulary: both reuse the **sales §5** `FormFooter` (`primaryTone` + `secondaryTone` + intrinsic-width danger-text secondary) with **no new stacked mode**. restore-confirm = side-by-side danger primary; found-copies = side-by-side safe filled primary + intrinsic-width danger-text secondary. The long overwrite verb moves to **open questions** (shorten to fit, or accept a new single-consumer stacked mode as a last resort). |
| 3 | **restore-confirm button order contradicts itself.** Render shows the red «رجّع النسخة» on the **left** (the dropped `swapOrder`); the decision text + `form_footer.dart` put it on the right. | `form_footer.dart` builds `Row[Expanded(primary), Expanded(secondary)]` → primary at **start = right** in RTL. Ship **danger primary right, «إلغاء» left**, identical to sales expense-delete §6. **No `swapOrder` param.** Render illustrative. |
| 4 | **Sheet-header glyph/tone across the three sheets.** restore-confirm = `AppIcons.restore` + `danger`; backup-copies = `AppIcons.restore` + `info`; found-copies = `AppIcons.backup` + `info` + close. | Coherent and kept: the header icon **names the verb**, the tone **escalates** (info picker → danger confirm) — same rule as sales §6 (header tone reflects action). `AppIcons.warning` (the triangle) is reserved for the **inline data-loss line only** (restore pending line, found-copies `CalloutPanel`), so the red triangle means "data loss" and nothing else. |
| 5 | **One glyph, two names.** restore-confirm's "triangle-alert" and found-copies' "triangleAlert" are the **same** constant. | Verified against `lib/app/theme/app_icons.dart`: it is **`AppIcons.warning`** (0xe193). `AppIcons.restore` (0xe148), `AppIcons.backup` (0xe088, cloud) and `AppIcons.spreadsheet` (0xe326) all exist. The **one genuinely new glyph is `AppIcons.info`** — the same addition products §9 already makes. Use the real constant names in `_components.md`. |
| 6 | **`CustomElevatedButton` busy-state change is app-wide.** export's decision moves the spinner into the icon slot, keeps the label, and adds per-tone disabled + a tone-coloured spinner — but this also changes the loading look of the **FormFooter save** buttons products, sales and debts already decided. | Adopt **once, app-wide**; it is additive (label-kept busy is an improvement, not a regression) but **re-confirm at handoff** against the three prior groups' save footers. Logged as a kit delta, not just an export detail. |
| 7 | **Pending tone diverges from home.** home `BackupStatusChip` pending-stale = **warning/amber700**, gated `linked && pending && lastBackupAt < today`. backup-card same-session pending = **info/blue700** («في تغييرات لسه ما اتنسختش»). | Sanctioned split **by staleness** (directions pin "pending=warning/info"): **info** while same-day (not yet backed up), **warning** once stale overnight. The **card is the source of truth** (detail), the home **chip is the glance**. settings-b drops the app-bar chip, so the two never contradict on the settings screen. |
| 8 | **Restore-flow copy mixes registers.** card «استرجاع نسخة» (shipped ARB, a directions invariant) → picker row «استرجاع» → confirm button «رجّع النسخة» (title «ترجّع النسخة دي؟»). restore-confirm flagged «استرجاع» as MSA drift. | Intentional: the **entry points keep the shipped ARB** «استرجاع نسخة» (noun label), and the **confirm action echoes its own Egyptian title** «رجّع النسخة» (verb). Owner sign-off tracked as an open question. |
| 9 | **QuantityStepper sizing.** settings passes `size: 32`; sales §12 wants the ± grown toward a 48 track (from the hardcoded 28). | One additive `size` param (default 28) that **also drives a ≥48 hit area** regardless of visual size: settings = 32, sale-line keeps its larger target. One kit change, both consumers. |

## Open questions for the owner (≤5)

1. **found-copies overwrite verb:** «انسخ الموبايل ده بدل الأقدم» (~27 chars) won't fit beside «استرجاع نسخة» at 1.3×. Shorten the verb to keep the side-by-side footer (recommended), or accept a new single-consumer stacked `FormFooter` mode?
2. **Pending tone reconciliation:** confirm same-day pending = **info** and overnight-stale = **warning** are two distinct states (not one), so the home chip and the backup card never disagree?
3. **restore-confirm `pending:false`:** the reversible restore (same sheet minus the data-loss line) is undrawn by all three variants — confirm the no-unsaved-changes copy.
4. **`CustomElevatedButton` busy look:** the app-wide spinner-in-icon-slot change touches the save footers of products/sales/debts already signed off — approve the new loading look group-wide before build?
5. **Restore-flow register:** keep the noun entry «استرجاع نسخة» vs the verb confirm «رجّع النسخة» split, or unify to one verb across the flow?
