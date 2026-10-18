# Iterations — settings/settings

## Variant A

# settings/settings — variant A «لوحة واحدة» (one dense control board)

Family A thesis: Settings is a 2-second status board — "is my data safe? is everything set?" —
then act inline. Keep card order, compress every row, surface live backup state in the app bar,
label every action in place. Power-user density; nothing opens that could stay inline.

## Plan → review against brief (frontend-design)

Brand fixed (blue600/700, Cairo, Lucide, light-only, Latin digits, «ج.م»). No palette/type freedom —
the "distinctive choice" axis here is **IA + density**, not colour/type. So the design bet is spent on
interaction, exactly as the group directions demand (families differ only in HOW).

Component vocabulary → build:
- **AppBarStatusChip** — home's BackupStatusChip in the AppScaffold.actions slot: cloud glyph + «محفوظة»
  success-tone pill. The 2-second answer lives in the app bar.
- **SettingRow** — ONE unified row shape (label column inline-start, control/value inline-end, minH 48)
  for shop / language / currency / threshold. Kills the Wrap-vs-ListTile rhythm split (P2-4).
- **LockedBadge** — currency read-only = outline CustomBadge «جنيه مصري · ج.م», muted ink, NO chevron
  (kills the Figma false affordance P2-5/6).
- **InlineStepperRow** — threshold QuantityStepper framed size:32 inline (P2-3).
- **BackupStatusRow** — the one StatusRail-accented row; health tone only, quiet when ok; promoted
  status line «آخر نسخة: النهارده 2:14 م»; cloud icon tinted with lineColor; «نسخ دلوقتي»/«استرجاع نسخة»
  inline. (linked+healthy render.)
- **ScopeExportGrid** — 2 caption groups: «النهارده» over المخزون/النواقص/العملاء, «الشهر ده» over
  المبيعات/الأرباح; caption «كل زر بيعمل ملف Excel ويفتح المشاركة». Rhythm unified with backup buttons.

Fixes closed: P1-1 (backup+export are their own cards, reachable — invariant), P1-2 (address = meta 3rd
line on shop row), P2-3/4/5/6/7 (size:32 stepper, one row shape, LockedBadge no chevron, grouped phone).

Not-default check: no ALL-CAPS eyebrows, no 01/02 numbering, the «·» separators are the app's own
functional strings (currency/subtitle/hint), not decoration. One shadow level, tonal surfaces on grey.

Required states: populated only. Realistic data: محل الجنزوري للزيوت, 010 1234 5678, address, threshold 3.

## Plan review-against-brief (frontend-design)

Free axis = IA + density only (brand/type/light fixed). Boldness spent in ONE place: the app-bar
backup pill (the 2-second «داتاي محفوظة؟» answer). Everything else quiet. Not-default check passed:
no ALL-CAPS eyebrows, no 01/02, the «·» are the app's own ARB strings (currency/subtitle/hint/note),
cards are oil's real white SectionCard (14px, 1px outline-variant) — mandated kit, not a generic SaaS
card graft. Revised two plan assumptions against code:
- **AppBarStatusChip reuse = blue700 fill + white text + cloud `backup` glyph + `backupPill` «آخر نسخة
  2:14 م»** (read `home/view/widgets/backup_status_chip.dart`), NOT a green «محفوظة» pill (my invention,
  dropped). Home's chip is non-tappable, so the settings copy is a plain status indicator — tapping does
  nothing here, which is correct.
- **Rail only for info/warning/danger.** Populated = linked+healthy, so BackupStatusRow draws **no**
  StatusRail (quiet-when-ok, matches sales §2 كاش/خالصة); the cloud icon carries the success-green
  `lineColor` and the promoted status line «آخر نسخة: النهارده 2:14 م» is the signal.

Real strings pulled from `app_ar.arb`: settingsShop «بيانات المحل», settingsOnInvoice «على الفاتورة»,
settingsLanguage «اللغة», languageArabic «العربية» (NOT «عربي»), settingsCurrencyValue «جنيه مصري · ج.م»,
settingsMinSealed «حد النقص الافتراضي» + hint «للمنتجات الجديدة · بالجراكن», backupTitle/backupLast/
backupNote/backupNow/backupRestore, exportTitle + 5 labels, dayToday «النهارده», homeThisMonth «الشهر ده».
Data matched to variant-b: «محل الجنزوري للزيوت» · «010 0000 0000» · «15 شارع ترعة الزمر، فيصل — الجيزة».

Kit deltas this variant needs (for decision stage):
- new `SettingsView` app-bar **actions slot** the router fills with the reused `BackupStatusChip`
  (settings imports no feature; home keeps its own pill).
- 2nd consumer of products §2 **outline `CustomBadge`** = the currency LockedBadge (muted ink, no chevron).
- P1-1 decoupling (backup/export cards outside the `SettingsLoaded` switch) = structural, invisible in populated.
- Debug gallery row omitted (kDebugMode-only, not production IA).

## Iterations

- **iter 1** — built CSS + populated section; rendered 1×, 1.3×, --full. Saw: layout reads as the
  intended 2-second board (app-bar blue backup pill = the «داتاي محفوظة؟» answer; 4 cards in audit order;
  backup card healthy = no rail, green-tinted cloud + promoted status line; export 2 scope groups). 1.3×
  survived — SettingRows wrap the control under the label (label `flex:1 min-width`, row `flex-wrap`),
  segmented/currency/stepper all intact, no clip, no overflow. One flaw: the «الشهر ده» export row
  (2 buttons at `flex:1 1 28%`) didn't fill the row — left a dead gap, read like a bug not intent.
- **iter 2** — changed `.btn-xl` to `flex:1 1 0; min-width:88px` so each `.ex-grid` fills its own row
  (group 1 = thirds, group 2 = halves), unifying rhythm with the backup buttons (both 48px, s8 gap →
  closes export P2-2). Re-rendered --full: both scope rows now edge-to-edge, balanced.
- **iter 3** — three hard-rule fixes. (a) Phone drew reversed «0000 0000 010»: bare `<bdi>` is `dir=auto`
  and digits-only inherited RTL, flipping the groups → `<bdi dir="ltr">010 0000 0000</bdi>`, now correct
  (closes P2-7). (b) Segment buttons were 42px < the 48 min → bumped to 48px (control ≈56px with the 3px
  inset track). (c) Stepper padding 4→3px so the stepper frame (~56px) matches the segmented control
  height — the two SettingRow controls line up, right for a "compressed" board. Re-rendered --full, 1.3×
  and the 844 frame, all clean (no PROBLEMS): phone order correct, «المخزون» doesn't spill at 1.3×, both
  export rows fill. Shipped.

## Variant B

# settings/settings — variant B («نفس الشكل، مظبوط», conservative)

Family B = lowest blast radius. Keep the exact IA (shop card → prefs card → backup card → export
card → 5-tab nav), fix only the audit's P1s inside existing kit params. Required state: `populated`.

## Plan (frontend-design: plan → review-against-brief)

**This is not a from-scratch aesthetic brief** — brand is fixed (Cairo, blue600/700, light-only,
AppTone ladder, AppRadii, AppSpacing) and the kit is chosen. "Design plan" here = IA + which kit
params close the audit, not a new palette/type system. Token system is `tokens.md`, used as-is.

- **Color:** code `--c-*` only. Status inks are 700 on white cards. Backup icon tinted with the
  status `lineColor`. No new vars, no `--p-*`.
- **Type:** Cairo. Card titles `bold15`, row titles `semi14`, subtitles/meta `regular12`
  onSurfaceVariant, money/suffix frame where amounts appear (none on this screen).
- **Layout:** single `ListView`, 16px gutter, four stacked cards + bottom nav. Unchanged order.
- **Principles:** recognisability over novelty; every pixel maps 1:1 to oil's kit.

### P1/P-fixes this variant renders
1. **extraCards decoupled from load** — backup + export are router-injected siblings, not inside the
   `SettingsLoaded` switch. Visual is identical in `populated`; the decoupling is the handoff note
   (so «استرجاع نسخة» survives a shop-row load/error). Noted, not drawn.
2. **shopAddress as AppListTile `meta` third line** — «محل الجنزوري للزيوت», phone, address stacked.
3. **Grouped phone** «010 0000 0000» (bidi-isolated), not raw `01000000000`.
4. **QuantityStepper size:32** on the threshold row (P2-3, was 28dp).
5. **Row rhythm unified** (P2-4): the three prefs rows share one padding + one label/control anatomy.
6. **Currency read-only treatment** (P2-5/6): no chevron (kills the Figma false affordance), value
   muted — distinct from the tappable shop row (which keeps the forward chevron).
7. **Backup card linked + online-pending fix** (backup P1-1/1-2): SoftStatusBadge info
   «في تغييرات لسه ما اتنسختش» as the promoted status (does NOT fall through to green «آخر نسخة»),
   last-backup demoted beneath, note gated to linked, leading icon tinted with the line tone.
8. **Export scope captions** (export P1-1): caption «كل زر بيعمل ملف Excel ويفتح المشاركة» + two
   groups «النهارده» (مخزون/نواقص/عملاء) and «الشهر ده» (مبيعات/أرباح); button rhythm unified with
   backup (P2-2: one height, s8 gap + runSpacing).

### Review against the brief (generic-tell check)
- No ALL-CAPS eyebrows; group labels are Arabic words («النهارده»/«الشهر ده»), functional scope cues.
- The `·` middle dots are **shipped ARB strings** (settingsCurrencyValue, backupNote, minSealedHint),
  not decorative meta chains — kept verbatim per the brief's "quote the real ARB" rule.
- No gradient pills, no emoji, no `01/02` numbering. One shadow level (card border, not shadow).
- Chevron mirrors: forward drill = `chevron-left` (e06e) in this RTL UI. Back is n/a (root tab).
- Data is real oil-shop: «محل الجنزوري للزيوت», «010 0000 0000», «15 شارع ترعة الزمر, فيصل».

## Iterations

- **iter 1** — Rendered populated (1×, 1.3×, --full). Saw: all P1s close (address third line, grouped
  phone «010 0000 0000», no currency chevron, stepper size:32, backup pending info badge «في تغييرات
  لسه ما اتنسختش» promoted above a demoted «آخر نسخة», export caption + «النهارده»/«الشهر ده» groups).
  Clean renders, no PROBLEMS; 1.3× wraps (address 2 lines, backup actions stay side-by-side) with no
  overflow. Fixed two kit-fidelity nits: the soft status badge ink → `tone.onContainer` (blue700, was
  on-surface grey) to match the «على الفاتورة» info badge; and the badge now hugs content
  (`align-items:flex-start`) so it reads as a `CustomBadge` pill, not a full-width banner.
- **iter 2** — Invoked `frontend-design:frontend-design` + `design:ux-copy`; checked every string against
  `lib/l10n/arb/app_ar.arb`. Confirmed verbatim: `settingsShop` «بيانات المحل», `settingsMinSealed`
  «حد النقص الافتراضي», `settingsMinSealedHint` «للمنتجات الجديدة · بالجراكن», `settingsCurrencyValue`,
  `languageArabic` «العربية» (ARB uses «العربية», not «عربي» — kept), `backupTitle`, `backupNote`,
  `backupNow`, `backupRestore`, `exportTitle`, and the five file labels (customers→`homeCustomers` «العملاء»,
  sales→`navSales` «المبيعات», rest `export*`). Fixes this pass:
  1. **Touch targets** — export buttons `min-height:44px`→48px (brief ≥48 rule); seg buttons 40px→44px
     inside a 48px track.
  2. **Phone wrap at 1.3×** — grouped «010 0000 0000» broke across lines at the group spaces. Replaced with a
     realistic number «010 1234 5678» (brief rule 8, no placeholder) wrapped `white-space:nowrap`. Handoff:
     the real `AppFormat` grouping should use U+00A0 so `Text` can't break mid-number.
  3. **Off-set paddings** — `3px`/`7px` (badge, seg, seg button) replaced with AppSpacing tokens (`s2`/`s4`/`s6`).
  Re-rendered 1× and 1.3× `--full`: phone holds one line, export grid + nav survive, no overflow/PROBLEMS.

## Variant C

# settings/settings — variant C «الأمان الأول» (jobs-first, data-safety leads)

Family C: re-order the hub around the owner's jobs, not a flat field list. Data-safety is the
anxiety → it **leads**. Three `SectionHeader`-labelled intent groups. Single bold bet: export
collapses from the 5-button block to one intent row → grouped today/month sheet (sheet is a
separate surface; here only the row).

## Plan (frontend-design plan → review-against-brief)

Brand fixed (no palette/type freedom): blue600 primary, Cairo, light-only, Latin digits, «ج.م».
So "distinctiveness" is spent on **IA + the hero**, exactly as the family demands.

### Layout (top→bottom, one scroll)
```
AppBar «الإعدادات»
──────────────
SectionHeader «بياناتك»
  DataSafetyHero  (backup restyled status-first — the loud element)
    [cloud icon tinted status]  «بياناتك محفوظة»            (hero line, success ink, bold)
                                 آخر نسخة: النهارده 2:14 م   (quiet line beneath, isolated {when})
    [ نسخ دلوقتي (tonal info) ] [ استرجاع نسخة (neutral outline) ]
  ExportIntentRow  «تصدير Excel» → chevron  (one row; opens ScopeExportSheet)
SectionHeader «محلك»
  ShopRow  «محل الشيخ للزيوت» · badge «على الفاتورة»
           010 1234 5678                 (grouped phone, bdi)
           شارع الجمهورية، المنصورة      (address meta third line — P1-2 fix)
           → chevron → shop sheet
SectionHeader «تفضيلات»
  LanguageRow  «اللغة»            [ English | العربية ]  (segmented)
  CurrencyRow  «العملة»  locked   جنيه مصري · ج.م         (muted, no chevron — P2-6 fix)
  ThresholdRow «حد النقص الافتراضي» / «للمنتجات الجديدة · بالجراكن»  [− 3 +]  (stepper size:32)
BottomNav (5 tabs, settings active)
```

### Decisions vs brief / audit
- **P1-1** backup+export decoupled from `SettingsLoaded`: here they are the leading «بياناتك» group,
  structurally outside prefs — matches router `leadingCards:`. (Only populated state required.)
- **P1-2** address surfaced as the shop row's third meta line.
- **P2-6** currency gets a muted/locked treatment (lock glyph, no chevron) → kills the dead-end
  false affordance without a rail.
- **P2-7** grouped phone «010 1234 5678».
- **P2-3** threshold stepper visually size:32.
- Hero reuses **debts TotalHeroHeader** composition (SectionCard, status label hero + demoted line).
- Export reuses `dayToday «النهارده»` / `homeThisMonth «الشهر ده»` captions **inside the sheet** (not
  on this screen); here the single row just carries the file-spreadsheet icon + chevron.
- SectionHeader placement = **over** DividedLists (debts §8), not inside cards.

### Review-against-brief (self-check for generic tells)
- No ALL-CAPS eyebrow (Arabic has no caps; headers are plain `onSurfaceVariant` labels). ✓
- No `01/02` numbering (groups aren't a sequence). ✓
- Backup hero status is a **plain line**, not a middle-dot meta chain; «آخر نسخة» is its own line. ✓
- One shadow level, tonal surfaces on grey page; cards = card + 1px outline-variant. ✓
- Boldness spent in ONE place: the DataSafetyHero. Everything else quiet rows. ✓

## Iterations
- **iter 1 (populated, 1× + 1.3× + --full):** Built on the plan. Applied advisor fixes before first
  render: drill chevrons use `chevron-left` (e06e, forward in RTL, debts §7); dropped the non-existent
  lock glyph — currency is muted title + value, no chevron, no icon (P2-6); dropped row-leading icons on
  prefs rows (no globe/languages glyph) — export keeps a success-tinted spreadsheet icon for
  discoverability; `.badge` fixed height→min-height+padding (no 1.3× clip); each segment ≥48px tall; stepper
  = 32px frame inside a 48px hit box (P2-3 look, padded target); deleted the empty/loading/error sections
  (only `populated` required). Render clean (exit 0, no PROBLEMS). Read 1× + 1.3×-full:
  - Hero loud green «بياناتك محفوظة», icon success-tinted, sub a sentence «آخر نسخة على ‹Google Drive›:
    ‹النهارده 2:14 م›» (bidi-isolated, no middle-dot chain). ✓
  - Export collapsed to one row; meta lists the 5 files as an Arabic comma list (discoverability kept). ✓
  - Shop: name + «على الفاتورة» badge, grouped phone bdi (P2-7), address third meta line (P1-2). ✓
  - Prefs: language seg (العربية rightmost + on), muted currency, threshold stepper [− 3 +]. ✓
  - 1.3×: hero sub + export meta wrap gracefully, stepper/seg intact, nothing clipped or overflowing. ✓
  No P0/P1 left open on this surface; stopped at iter 1 (passes audit + rubric).

## For the decision stage
- **IA is the family's bet:** three `SectionHeader` groups (بياناتك / محلك / تفضيلات); the backup card is
  restyled as the DataSafetyHero and, with the export intent-row, moves into a new router `leadingCards:`
  slot **before** preferences. So in C, `extraCards` is empty — both cards lead.
- **Kit delta:** `SettingsView(leadingCards:)` — a new slot beside `extraCards:`, router-filled with the
  DataSafetyHero then the ExportIntentRow. Settings still imports no feature.
- **DataSafetyHero state map** — only `ok` is drawn; the other states reuse the same composition:
  - **ok** → success «بياناتك محفوظة», icon success-tinted, «نسخ دلوقتي» + «استرجاع نسخة».
  - **online + pending** → info «في تغييرات لسه ما اتنسختش», icon info-tinted (backup-card P1-2).
  - **unlinked** → «اربط Google Drive» as the status line, and the first/primary button **relabels** to
    «اربط Google Drive» (no account/email UI — spec D2). This is where «Google Drive» is named.
  - icon tinted by the status `lineColor` in every state (backup-card P2-3).
- **«آخر نسخة: {when}»** uses ARB `backupLast` verbatim; `{when}` («النهارده 2:14 م») is bidi-isolated and
  `nowrap`. Google Drive is **not** named in the drawn ok hero (cloud icon + restore/backup buttons carry
  it); it surfaces in the unlinked relabel above — no middle-dot title chain («النسخ الاحتياطي · Google
  Drive» is dropped, the family thesis).
- **Footnote «بيحتفظ بآخر 3 نسخ…»: dropped.** The status-first hero carries safety; the footnote presumed
  linked state and added chrome (backup-card P1-1/P2-5). If kept elsewhere, gate it to linked.
- **New ARB keys** (owner sign-off): `بياناتك محفوظة`; the three group headers `بياناتك` / `محلك` /
  `تفضيلات`; the export row meta list `المخزون، النواقص، العملاء، المبيعات، الأرباح`; plus the carried
  backup-card proposals `اربط Google Drive` and `في تغييرات لسه ما اتنسختش`.
- **P1-1** (cards reachable during `SettingsLoading`/`SettingsError`) is structural here — the leading
  group sits outside the prefs switch — but not drawn, since only `populated` was required.
- Export's bold bet (one row → `ScopeExportSheet` grouped النهارده/الشهر ده) is a separate surface; this
  screen draws only the entry row.
