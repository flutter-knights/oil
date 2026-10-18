# settings-hub — components across the winners

Components across the seven winners (settings-b, shop-sheet-b, backup-card-b, backup-copies-sheet-a,
restore-confirm-a, found-copies-a, export-card-a). Anchor = **products**; reuse is marked **"same as
products/sales/debts §N"** against their `_components.md`. All paths under
`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib`.

Net kit delta this group implies: **no structural new kit** — seven additive extensions
(`DividedList` borderless flag · `AppListTile.semanticLabel` · `FormFooter` tones, already from
sales §5 · `QuantityStepper.size` · `CustomElevatedButton` busy-state, **app-wide** · `CustomSnackBar.showInfo`
· `AppFormat.fileSize`), **one new `AppIcons` glyph** (`info`, = products §9), **three feature-local
card/sheet rewrites**, and a handful of new ARB strings. The hub itself invents **nothing** — it is
the group's reuse floor.

---

## 1. AppScaffold — the hub app bar — **same as products §17 / debts §17**
- **Purpose:** the settings-tab shell.
- **Anatomy:** root tab, title «الإعدادات», **no** primary action (settings has no create/domain action),
  **no** back button (a root tab, so no `chevron-right`).
- **Reused as-is:** `core/widgets/app_scaffold.dart`.
- **Used by:** settings/settings.

## 2. DividedList — grouped rows — **same as products / debts, + borderless flag**
- **Purpose:** the hub's two row groups (shop identity; language/currency/threshold) and the
  backup-copies sheet's copy list.
- **Anatomy:** ruled list inside a `SectionCard`.
- **Delta:** add a **borderless flag** so the list can sit directly inside an `AppBottomSheet` (today it
  wraps a bordered `SectionCard`) — needed by backup-copies-sheet; or fall back to `Column + Divider`.
- **Tokens:** `--c-outline-variant` rules, `--c-card`.
- **Extends:** `core/widgets/divided_list.dart`.
- **Used by:** settings/settings (2 groups), backup/backup-copies-sheet.

## 3. SectionCard — card shape — **same as products §7 / sales §7**
- **Purpose:** the shop + prefs cards (via DividedList), the backup card, the export card.
- **Reused as-is:** `core/widgets/section_card.dart`.
- **Used by:** settings/settings, backup/backup-card, export/export-card.

## 4. SectionHeader — in-card label — **same as products §7**
- **Purpose:** the export card's «تصدير Excel» heading over the two scope groups.
- **Anatomy / tokens:** same as products «SectionHeader»; bidi-isolate «Excel».
- **Reused as-is:** `core/widgets/section_header.dart`.
- **Used by:** export/export-card.

## 5. AppListTile + meta — the prefs/identity/copy row — **same as products / debts, + semanticLabel**
- **Purpose:** every hub row and every backup-copies row.
- **Anatomy:** `title` + optional `badge` + `subtitle` + **`meta` third line** (shopAddress, P1-2);
  trailing varies per row (segmented control · stepper · «استرجاع» text). Shop row: title «بيانات المحل»,
  `badge` «على الفاتورة», subtitle `name · grouped phone` (bdi, dir=ltr, nowrap, U+00A0 groups), meta
  `shopAddress`, `showChevron` (mirrored → `chevron-right` in RTL). Currency row: `onTap: null`, **no
  chevron** (kills the P2-6 false affordance). Copy row: title «النهارده 2:14 م» (bdi time, hero),
  subtitle «2.4 ميجا» (quiet), trailing `Row[Icon(restore), Text(«استرجاع», primary-ink)]`,
  `showChevron: false`, whole-row `onTap` → restore-confirm.
- **States:** resting; read-only (no chevron, no onTap); trailing-action (copy rows).
- **Delta:** add **`semanticLabel`** applied with `ExcludeSemantics` (so the SR label «استرجاع نسخة
  {day} {time}» doesn't fold under `MergeSemantics`) — from backup-copies.
- **Tokens:** `--c-on-surface-variant` (meta), `--c-primary-ink` («استرجاع» text), `--c-outline-variant`.
- **Extends:** `core/widgets/app_list_tile.dart` (`badge` / `meta` / `subtitle` / `trailing` /
  `showChevron` already exist; only `semanticLabel` is new).
- **Used by:** settings/settings (shop + 3 prefs rows), backup/backup-copies-sheet (copy rows).

## 6. CustomSegmentedControl — language toggle — **same as products §3 / sales §4 / debts §4**
- **Purpose:** العربية / English on the language row.
- **Anatomy / tokens:** two segments, ≥48dp hit area, selected = `--c-primary` fill. The audit's 44px
  slip is cosmetic — the kit control is already min-48.
- **Reused as-is:** `core/widgets/custom_segmented_control.dart`.
- **Used by:** settings/settings.

## 7. QuantityStepper — threshold stepper — **extends products (size contemplated) + sales §12**
- **Purpose:** «حد النقص الافتراضي»; every step saves.
- **Anatomy:** framed ± with the value between; passed `size: 32` on the hub row.
- **Delta:** one additive **`size`** param (default 28) that **also drives a ≥48 hit area** regardless of
  visual size — reconciles settings (`size: 32`) with sales §12's 48dp-track goal in one change.
- **Tokens:** `--c-primary` (± glyphs), `--c-surface`.
- **Extends:** `core/widgets/quantity_stepper.dart`.
- **Used by:** settings/settings; sale-line-sheet (sales §12).

## 8. CustomTextInput ×3 — the shop-sheet fields — **same as products §5 / sales §11**
- **Purpose:** name / phone / address in بيانات المحل.
- **Anatomy:** `FieldLabel` (required `*` / «اختياري» via a neutral soft `CustomBadge`); name
  `isRequired`, `textInputAction: next`; phone `isOptional`, `keyboardType: phone`,
  `textDirection: ltr`, `inputFormatters: [DigitsInputFormatter.asciiDigits]`, `hint '010 1234 5678'`,
  `textInputAction: next` — **renders `TextAlign.right`** (`custom_text_input.dart:89-94` switches on the
  app-wide RTL `Directionality` whenever `textDirection` is set); address `minLines: 1, maxLines: 3`,
  `textInputAction: done`, `onSubmitted → submit` (the name→phone→address→submit chain).
- **States:** default · focused · error (red600 1px rest / 1.5px focus border, red700 `errorStyle` text —
  `light_theme.dart:128`) · `isBusy` (footer spinner).
- **Tokens:** `--c-outline`, `--c-on-surface-variant`, `--c-danger-ink` / `error` (red600) border.
- **Reused as-is:** `core/widgets/custom_text_input.dart`, `field_label.dart`, `custom_badge.dart`
  (`helperMaxLines`/`errorMaxLines` already added by products §5; `minLines`/`maxLines`/`hint`/
  `textInputAction`/`textDirection` are existing params). No new param.
- **Used by:** settings/shop-sheet.

## 9. CustomBadge — soft variant — **same as sales §3** (*not* products §2 outline)
- **Purpose:** the quiet info/neutral chips in the hub and sheet.
- **Anatomy:** soft `CustomBadge(tone, solid: false)` = `tone.container` fill + **`tone.onContainer`
  ink** (sales' one ink rule). Hub «على الفاتورة» = `info` (ink blue700). shop-sheet «اختياري» =
  `neutral` (grey050 fill / grey950 ink). backup-card pending badge is **optional** — the graft turns the
  pending caveat into a plain tinted `Text` (TS.semi14, info ink), badge not required.
- **States:** single resting state.
- **Tokens:** per `app_tone.dart` `ToneColors` (`container` / `onContainer`).
- **Reused as-is:** `core/widgets/custom_badge.dart` (soft variant already in the kit; the products
  outline mode-chip stays products-only).
- **Used by:** settings/settings (info), settings/shop-sheet (neutral), backup/backup-card (optional).

## 10. FormFooter — tone extensions — **extends products §4 + sales §5** (no new stacked mode)
- **Purpose:** the sheet/sticky footer across shop-sheet, restore-confirm, found-copies, export busy.
- **Consolidated use (all additive, all already decided in sales §5):**
  - shop-sheet: `decorated: false`, full-width default «حفظ», `isLoading: state.isBusy`.
  - restore-confirm: **`primaryTone: danger`**, side-by-side, **danger primary at start = right** in RTL,
    «إلغاء» secondary left — `Row[Expanded(primary), Expanded(secondary)]`, identical to sales
    expense-delete §6. **No `swapOrder`, no stacked.**
  - found-copies: safe **filled primary** «استرجاع نسخة» (default tone — a fresh install loses nothing) +
    **`secondaryTone: danger` intrinsic-width** text secondary «نسخ الموبايل ده» (sales §5). The overwrite
    verb must stay short enough to sit beside the primary at 1.3× (see summary open-Q 1).
- **Tokens:** primary/secondary via `CustomElevatedButton(tone:)`.
- **Extends:** `core/widgets/form_footer.dart` — `primaryTone` (products §4), `secondaryTone` +
  intrinsic-width (sales §5). **No new param this group.**
- **Used by:** settings/shop-sheet, backup/restore-confirm-sheet, backup/found-copies-sheet.

## 11. AppBottomSheet + SheetHeader + SheetDragHandle — the sheet shell — **same as products §6 / sales §6**
- **Purpose:** the form-in-a-sheet / picker / confirm archetype (14px radius, drag handle, SheetHeader).
- **Header tone reflects the action** (sales §6 rule): shop-sheet = neutral + subtitle «الاسم والتليفون
  والعنوان بيظهروا في الفاتورة»; backup-copies = `tone: info`, `icon: AppIcons.restore`, title «اختار
  نسخة»; restore-confirm = `tone: danger`, `icon: AppIcons.restore`, title «ترجّع النسخة دي؟», subtitle
  «النهارده 2:14 م»; found-copies = `tone: info`, `icon: AppIcons.backup`, `showClose: true`, title «في
  نسخ على الحساب ده». `AppIcons.warning` (the triangle) is **never** a header glyph here — reserved for the
  inline data-loss line (§12).
- **States:** resting · `isBusy` (footer spinner) · pop(true)/pop(false) on confirm sheets.
- **Reused as-is:** `core/widgets/app_bottom_sheet.dart`, `sheet_header.dart` (`tone`, `subtitle`, `icon`,
  `showClose` all exist). Fix: switch the empty-snackbar / close-X **physical** padding to logical insets
  for RTL (backup-copies + found-copies ship-fixups).
- **Used by:** settings/shop-sheet, backup/backup-copies-sheet, backup/restore-confirm-sheet,
  backup/found-copies-sheet.

## 12. CalloutPanel (danger) — the overwrite-consequence line — **same as sales (reused unchanged)**
- **Purpose:** escalate the data-loss consequence directly above the footer (found-copies) and the
  inline pending-overwrite line (restore-confirm).
- **Anatomy:** found-copies = `CalloutPanel(tone: danger, icon: AppIcons.warning)` → title ink =
  `danger.onContainer` (red700), glyph + SemiBold (**not colour-only**, WCAG 1.4.1). restore-confirm =
  the same mechanism inline: `Row[Icon(AppIcons.warning, danger ink), Text(TS.semibold13, danger ink)]`.
- **Tokens:** `--c-danger-container` fill, `--c-danger-ink` (red700).
- **Reused as-is:** `core/widgets/callout_panel.dart`; `AppIcons.warning` (0xe193) is the **only** danger
  triangle and means "data loss" and nothing else.
- **Used by:** backup/found-copies-sheet, backup/restore-confirm-sheet.

## 13. CustomElevatedButton — variants + **app-wide busy-state delta**
- **Purpose:** every action button: tonal «نسخ دلوقتي» / «اربط Google Drive», ghost «استرجاع نسخة»,
  tonal-success export buttons, filled-danger «رجّع النسخة», filled-primary «استرجاع نسخة» + danger-text
  secondary (found-copies).
- **Delta (additive, but app-wide — see summary conflict #6):** keep the text label in the busy state,
  move the spinner into the **leading (icon)** slot, add **per-tone disabled** bg/fg and a **`tone.color`
  spinner** (so a busy tonal-success button stays green-tinted, not blue). This also re-skins the
  **FormFooter save** busy look in products / sales / debts — re-confirm at handoff.
- **Tokens:** per-`tone` fills/inks; `success` spinner = green700, `danger` fill = red600/white (~4.8:1).
- **Extends:** `core/widgets/custom_elevated_button.dart`.
- **Used by:** every surface in the group (and, through the delta, prior groups' save footers).

## 14. CustomSnackBar — **new `showInfo` static**
- **Purpose:** the info-tone empty/feedback snackbar.
- **Anatomy:** `showInfo(tone: AppTone.info, icon: AppIcons.info)` over the existing
  tone-parameterised `_show`; empty backup-copies «مفيش نسخ على حساب جوجل ده» (sheet never opens);
  shop-sheet success «اتحفظت بيانات المحل» / root-overlay failure «حصلت مشكلة، حاول تاني».
- **Extends:** `core/widgets/custom_snackbar.dart`.
- **Used by:** backup/backup-copies-sheet (empty), settings/shop-sheet (save result).

## 15. Empty / loading / error — **same as products #7 / debts §16**
- **Purpose:** the non-populated states.
- **Anatomy:** loading = kit `CircularProgressIndicator` (**no skeleton**); backup-copies loading = the
  host card's «استرجاع نسخة» button spinning (`choosing`), sheet stays closed; `CustomErrorView` /
  `CustomEmptyView` for shop/prefs — drawn **outside** the `SettingsLoaded` switch (router P1-1) so
  «استرجاع نسخة» stays reachable while shop/prefs load or error.
- **Reused as-is:** `core/widgets/custom_empty_view.dart`, `custom_error_view.dart`,
  `scrollable_center.dart`.
- **Used by:** all surfaces.

## 16. AppFormat.fileSize — **new util** (shared)
- **Purpose:** bytes → «2.4 ميجا» (Latin digits), from `BackupCopy.size`.
- **Anatomy:** one formatter + one ARB size string; the «النهارده 2:14 م» stamp reuses the existing
  relative-day + `backupDayTime` formatting.
- **Extends:** `core/utils/app_format.dart` (not a widget).
- **Used by:** backup/backup-copies-sheet (subtitle), backup/found-copies-sheet (reassurance).

## 17. AppIcons entries
- **New (one):** `info` (Lucide info) — the **same addition as products §9**.
- **Reuse (all exist, verified in `app/theme/app_icons.dart`):** `backup` (0xe088, cloud),
  `restore` (0xe148), `warning` (0xe193, the data-loss triangle), `spreadsheet` (0xe326, export buttons).
- **Extends:** `app/theme/app_icons.dart`. Lucide only.

---

## Feature-local rewrites / wiring
- **backup card** (`features/backup/view/widgets/backup_card.dart`): status block reordered — pending
  caveat «في تغييرات لسه ما اتنسختش» **first** (TS.semi14, info ink), «آخر نسخة: …» demoted (TS.regular12);
  leading icon tinted with the status `lineColor`; `backupConnect` added to `_leastButtonWidth`'s measured
  labels so the unlinked state reflows on the right word.
- **export card** (`features/export/view/widgets/export_card.dart` + `export_text.dart`): two scope
  groups «النهارده» (stock/shortages/customers) + «الشهر ده» (sales/profits) under the caption, each a
  `LayoutBuilder → Wrap` (keep the shipped `_leastButtonWidth × textScaler` reflow; `spacing: s12,
  runSpacing: s4`). No period picker (spec D5).
- **sheets** (`backup_copies_sheet.dart`, `restore_confirm_sheet.dart`, `found_copies_sheet.dart`):
  markup changes only — no new widget.
- **router / host:** `SettingsView(extraCards:)` holds backup then export after the prefs card; both cards
  are injected as siblings of the `SettingsLoaded` switch (P1-1). settings imports **no** feature; no
  `leadingCards`, no reorder (family-C rejected). The home app-bar `BackupStatusChip` is **not** reused on
  settings (it would reassure while the card says pending — the P1#2 bug).

## New ARB keys (owner sign-off)
`backupConnect` «اربط Google Drive» (join «Google Drive» with U+00A0), `backupConnectHint` (unlinked
explainer — no account/email/schedule wording, spec D2), `backupPendingLine` «في تغييرات لسه ما
اتنسختش», `restoreConfirmAction` «رجّع النسخة», the shop-sheet subtitle «الاسم والتليفون والعنوان
بيظهروا في الفاتورة», `exportNote` «كل زر بيعمل ملف Excel ويفتح المشاركة», one `fileSize` size string,
and the found-copies split (fact / restore-lead / overwrite verb). Scope labels reuse `dayToday`
«النهارده» / `homeThisMonth` «الشهر ده»; keep the shipped «نسخ دلوقتي» / «استرجاع نسخة».

## Reused unchanged (same as products / sales / debts)
`app_scaffold.dart`, `divided_list.dart`, `section_card.dart`, `section_header.dart`,
`app_list_tile.dart`, `custom_segmented_control.dart`, `custom_badge.dart` (soft, sales §3),
`app_bottom_sheet.dart`, `sheet_header.dart`, `callout_panel.dart`, `custom_text_input.dart`,
`field_label.dart`, `custom_elevated_button.dart`, `custom_empty_view.dart`, `custom_error_view.dart`,
`scrollable_center.dart`, `money_text.dart`. Loading = kit spinner, no skeleton (products #7); no FAB
(create/settings stay out of a FAB — settings has no create action at all).

