# settings-hub — variant directions

Group = the settings leaf hub + the backup & export cards it hosts, and their sheets.
Anchor = products; sales and debts are also consolidated — **reuse their kit, don't reinvent**
(`../../products/_components.md`, `../../sales/_components.md`, `../../debts/_components.md`).
Brand fixed, light-only: families differ by **IA + interaction**, never colour/font.
Surfaces (7): `settings/settings`, `settings/shop-sheet`, `backup/backup-card`,
`backup/backup-copies-sheet`, `backup/restore-confirm-sheet`, `backup/found-copies-sheet`,
`export/export-card`.

Images: only `settings/settings/before/figma.png` exists; the other six have no Figma frame and
were audited from code (noted in each `audit.md`). Image budget spent: 1.

Letters match products/sales/debts so the decision stage reads across groups:
**a = dense/power-user · b = conservative («نفس الشكل، مظبوط») · c = bold rethink.**

## Invariants — every family closes these, they differ only in HOW

- **settings:** backup + export cards render **outside** the `SettingsLoaded` switch (router injects
  them; shop/prefs may spin or error inline while «استرجاع نسخة» stays reachable). `shopAddress`
  shows as an AppListTile `meta` third line; phone grouped «010 0000 0000».
- **shop-sheet:** sheet gets a `subtitle` «الاسم والتليفون والعنوان بيظهروا في الفاتورة» (the cleared-field
  = dropped-from-invoice fix is copy-only); phone `hint '010 1234 5678'`; address `minLines:1,maxLines:3`;
  `textInputAction` chain name→phone→address→submit. Keep `fieldRequired` shared.
- **backup-card:** linked vs unlinked **look different**; first «نسخ دلوقتي» relabels «اربط Google Drive»
  (no account/email/switch UI — spec D2 holds). Online+pending must **not** fall through to green «آخر
  نسخة» — add info-tone «في تغييرات لسه ما اتنسختش». Leading icon tinted with the status `lineColor`.
  Keep «نسخ دلوقتي» / «استرجاع نسخة».
- **backup-copies-sheet:** restore-only (**no** «نسخة جديدة»); per-row «استرجاع» affordance + size
  «2.4 ميجا» on the subtitle; header icon `AppTone.info`; empty is neutral/info, not a red error.
- **restore-confirm:** `FormFooter(primaryTone: danger)` (prior-group decision; matches sales expense-delete);
  pending line carries the warning glyph + SemiBold (not colour-only). Title «ترجّع النسخة دي؟». **The
  danger-under-the-thumb problem is where families differ** — today `FormFooter` draws the primary first
  (right, RTL) at 50/50, so `primaryTone: danger` alone still seats the wipe under the resting thumb. Each
  family names its own mechanism (swap-order param · stacked footer · accept-order-with-glyph), below.
- **found-copies:** danger rides the **secondary** «نسخ الموبايل ده» via sales §5 `secondaryTone` +
  intrinsic-width text secondary (a fresh-install «استرجاع نسخة» loses nothing → primary stays default; do
  **not** set `primaryTone: danger` here). Decision fact «آخر نسخة: {when}» lifted to a bold line, `{when}`
  isolated; overwrite verb names the effect.
- **export-card:** scope captions reuse `dayToday «النهارده»` (stock/shortages/customers) + `homeThisMonth
  «الشهر ده»` (sales/profits); caption «كل زر بيعمل ملف Excel ويفتح المشاركة»; no period picker (spec D5).

Shared with anchor: back button right in RTL, no FAB (create/settings stay app-bar), loading = kit
spinner (no skeleton), tones per `widgets.md` (shortage=danger, آجل=warning, backup-made=success,
pending=warning/info, failed=danger).

---

## Family A — «لوحة واحدة» (one dense control board)

**Thesis:** Settings is a status board the owner scans in two seconds — "is my data safe?",
"is everything set?" — then acts inline. Keep the card order but compress every row, surface live
backup state in the **app bar**, and label every action in place. Power-user density; nothing opens
that could stay inline.

**Component vocabulary:** AppBarStatusChip (home's `BackupStatusChip` **reused** in a router-filled
`AppScaffold.actions` slot on `SettingsView` — settings imports no feature, home keeps its pill; the
justification is at-a-glance density) · SettingRow (one unified `AppListTile` shape for every prefs row +
`meta` line) · LockedBadge (read-only currency = outline `CustomBadge` + muted ink, no chevron — kills the
false affordance without a rail) · InlineStepperRow (`QuantityStepper framed, size:32` inline on threshold)
· BackupStatusRow (the **one** `StatusRail`-accented row — health tone only; quiet when ok; promoted status
line; linked/unlinked split) · ScopeExportGrid (two caption-labelled button groups, rhythm unified with
backup) · TrailingActionRow (backup-copies rows end in a trailing text «استرجاع» in place of the chevron;
size on the subtitle) · SwapOrderDangerFooter (restore-confirm: new `FormFooter` swap-order param seats
«إلغاء» under the resting thumb beside the danger primary — the dense, one-line footer).

## Family B — «نفس الشكل، مظبوط» (conservative evolution)

**Thesis:** Keep the exact IA the shop already knows — two prefs cards, backup card, export card, in
that order — and fix only the audit's P0/P1s inside existing kit params. Lowest blast radius, highest
recognisability: the "ship it" family. No new layout concepts, no new surfaces.

**Component vocabulary:** `SectionCard` + `DividedList` (unchanged order) · AppListTile+meta (address
third line, grouped phone) · SoftStatusBadge (`CustomBadge` soft, `tone.onContainer` ink — linked state +
pending «في تغييرات لسه ما اتنسختش») · `QuantityStepper size:32` · StackedDangerFooter (restore-confirm:
`FormFooter` stacks — danger primary on top, «إلغاء» full-width beneath nearest the thumb; also clears the
1.3× half-button wrap risk both sheet audits flag) + `secondaryTone` danger on found-copies secondary
(sales §5) · CompactRestoreRow (backup-copies rows keep the chevron **and** add a compact tonal «استرجاع»
button + size subtitle) · ScopeCaptionLine (export caption + «النهارده»/«الشهر ده» group labels) · sheet
`subtitle` slot (shop-sheet). Every piece is **shipped, or already decided in sales/products** (the
`secondaryTone`/`primaryTone` extensions, the byte formatter, and the «اربط Google Drive» ARB are the only
new bits, each a one-param or one-string add).

## Family C — «الأمان الأول» (jobs-first, data-safety leads)

**Thesis:** Re-order the hub around the owner's jobs, not a flat field list. Data-safety is the anxiety,
so it **leads**: the backup card is restyled into a status-forward hero and the **router injects it into a
new slot *before* the preferences card** (`SettingsView` gains a `leadingCards:` slot beside
`extraCards:`; settings still reads **no** feature — backup owns its own card). Three `SectionHeader`-
labelled groups (debts-style, headers over `DividedList`s): «بياناتك» (backup hero + export) · «محلك»
(shop identity) · «تفضيلات» (language, currency, threshold). **Single bold bet:** export collapses from the
heavy 5-button block to one intent row → a **grouped today/month export sheet**, so the hub stops carrying
export's weight. Sheets lead with the decision fact.

**Component vocabulary:** DataSafetyHero (backup card restyled status-first — **status is the hero line**
(«بياناتك محفوظة» / «في تغييرات لسه ما اتنسختش» / «اربط Google Drive»), with «آخر نسخة: {when}» a separate
line beneath — no middle-dot chain; borrows debts `TotalHeroHeader` composition; **stays visible, not
hidden behind a row**) · IntentSection (`SectionHeader` over `DividedList`, three groups بياناتك/محلك/
تفضيلات) · ExportIntentRow → ScopeExportSheet (the bold bet: one row «تصدير Excel» opens an `AppBottomSheet`
with the 5 files split under «النهارده»/«الشهر ده») · LeadFactRow (backup-copies rows lead with size +
relative day, «استرجاع» trailing) · DecisionFactHero (found-/restore-sheets open with «آخر نسخة: {when}»
bold, consequence demoted beneath) · SafeDefaultFooter (stacked: danger destructive on top, safe button the
resting target).

---

### Per-surface at a glance

| surface | a (dense) | b (conservative) | c (bold) |
|---|---|---|---|
| settings/settings | compressed rows, status chip in app bar | same cards/order, P1s fixed | 3 intent groups, backup hero leads |
| settings/shop-sheet | subtitle + full keyboard chain, tight | subtitle + hint + 3-line address | subtitle; same sheet shape |
| backup/backup-card | one StatusRail row, promoted line | card untouched + linked/pending fix | restyled as the DataSafetyHero |
| backup/backup-copies-sheet | trailing «استرجاع» text, size subtitle | chevron + compact «استرجاع» button | size+day lead, «استرجاع» trailing |
| backup/restore-confirm-sheet | swap-order one-line danger footer | stacked footer, «إلغاء» at thumb | DecisionFactHero + stacked footer |
| backup/found-copies-sheet | «آخر نسخة» bold line, one-line danger secondary | «آخر نسخة» bold line, stacked danger secondary | DecisionFactHero, stacked danger secondary |
| export/export-card | 2 scope groups, inline | caption + 2 scope groups, inline | one row → grouped today/month sheet |
