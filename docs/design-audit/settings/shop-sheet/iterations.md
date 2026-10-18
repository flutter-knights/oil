# Iterations — settings/shop-sheet

## Variant A


Skills: frontend-design:frontend-design, design:ux-copy.

## Plan (frontend-design pass)

Brand fixed (royal blue, Cairo, light-only, Latin digits, «ج.م»). No colour/type freedom — the
"distinctive choice" is **IA + interaction density**, per the family brief.

- **Palette:** code tokens only. Sheet = white card, neutral header (default tone, no icon mark —
  matches the expense/collection siblings). One accent surface max: the primary «حفظ». Validation
  uses danger-ink border + «مطلوب» text (700 ink).
- **Type:** Cairo. Title TS.bold18 (1.125rem), subtitle TS.regular13 (0.8125rem), field labels
  TS.medium12 (0.75rem), inputs TS.medium14 (0.875rem). No all-caps, no eyebrows, no middle-dot chains.
- **Layout:** `showModalBottomSheet` (AppBottomSheet, 14px top radius) over a **dimmed Family-A
  settings board** (compressed rows + app-bar backup chip). Sheet: handle → header (title+subtitle)
  → 3 stacked fields (name / phone LTR / address 3-line) → FormFooter(decorated:false) full-width
  «حفظ». Fields left-labelled, start-aligned, s12 gaps (A = tight).
- **Principles:** the sheet is a faithful, tightened reuse of the kit (`AppBottomSheet` +
  3× `CustomTextInput` + `FormFooter`). The density win is the **subtitle that doubles as the
  silent-data-loss warning**, the phone **format hint**, the **3-line address**, and the **keyboard
  chain** name→phone→address→submit. Nothing invented; no new token, no new feature.

ASCII:
```
[ dimmed settings board: appbar «الإعدادات» + backup chip · shop card · prefs · backup · export ]
───────────────────────────── scrim ─────────────────────────────
        ▭ handle
  بيانات المحل
  الاسم والتليفون والعنوان بيظهروا في الفاتورة      ← subtitle (fixes P1-1,#2)
  اسم المحل *            [ محل الجنزوري للزيوت      ]
  التليفون  اختياري      [ 010 1234 5678            ] (LTR, hint)
  العنوان   اختياري      [ ش الجمهورية، بجوار…       ] (3 lines)
  [            حفظ            ]                       ← full-width xl
```

## Review against the brief (anti-generic)

- No cream/terracotta, no dark, no acid accent — brand is pinned, light-only. OK.
- Not the SaaS-card kit: one sheet, one shadow (the modal), fields are bordered inputs not cards.
- No ALL-CAPS eyebrow, no `01/02`, no middle-dot decoration, no `→` on buttons, no emoji.
- Generic-default check: a plain "edit shop" sheet would be title + 3 fields with no context. The
  brief's own fix (subtitle = invoice-visibility warning) + format hint + 3-line address + keyboard
  chain are the specific, non-default choices. Kept.

Required states: `populated`, `validation`. Sheet drawn over its dimmed host inside the 390×844 frame.

## Code-faithfulness notes (verified from source)

- `FieldLabel` renders «اختياري» as a neutral soft `CustomBadge`, not plain text → `.opt` = grey050 fill, grey500 ink, no border.
- `inputDecorationTheme`: `errorBorder` = `lightColorScheme.error` = **red600** (`--c-danger-solid`); `errorStyle` + required `*` = `AppTone.danger.colors.color` = **red700** (`--c-danger-ink`). `.inp--err` border therefore red600; caption/`*` red700.
- No `autofocus` on this sheet (sales §11 added it only to the expense amount) → both states draw **at rest**: no caret, no focus ring, no keyboard.
- Keyboard chain is behaviour, not chrome → kept out of the mock; handed off below.

## Handoff (behaviour, not drawn)

- `textInputAction`: name `.next`, phone `.next`, address `.done` → `cubit.submit`. Address `minLines:1, maxLines:3`.
- Phone `hint:'010 1234 5678'`, forced LTR + ASCII digits (existing).
- Per-field required copy «اكتب اسم المحل» is the P2-6 *optional* idea only; shipped copy stays the shared `FieldError.required` → «مطلوب» (shared enum, do not ripple).

## Iterations

- iter 1 — Rendered `populated,validation` + `populated@1.3×`. Saw: both states clean, no PROBLEMS. Sheet composes handle→title+subtitle→3 rest fields→full-width «حفظ»; validation = empty name, red600 border + red700 «مطلوب» + `*`, phone/address kept, «حفظ» enabled. 1.3× survives — `.sheet max-height:calc(100%-48px)` + scrollable `.sbody` keep title and footer in frame, address wraps to 2 lines. Changed since cut-off: dropped invented in-field caret/kbnext glyphs (no `autofocus` → fields at rest); `.inp--err` → red600 border to match `errorBorder`; `.opt` → neutral soft badge (code-faithful `FieldLabel`); host de-tells (shop name as title line, grouped phone, address meta — no middle-dot; export card header split from «النهارده»/«الشهر ده» captions; `.expbtn` 40→48px; seg thumb radius onto `AppRadii`). Audit P1 (#1 subtitle, #2 invoice-visibility copy) and P2 (#3 3-line address, #4 keyboard chain handoff) closed; «What works» kit composition preserved.
- iter 2 — Fixed two code-fidelity misses the renders exposed. Phone was left-aligned: `CustomTextInput` right-aligns a forced-LTR field (textAlign.right under RTL), audit says keep start/right → `.val--ltr { text-align: end }`. Phone hint (P2-5) was invisible because the field was pre-filled with the hint string → populated now stores a distinct `012 2345 6789` (host card matches), validation clears the optional phone so the muted `010 1234 5678` hint shows with no error (the required-vs-optional empty contrast the subtitle warns about); `.ph` sized to `TS.regular13` (0.8125rem). Re-rendered populated,validation — both clean, phone reads right-aligned, hint distinguishable. Done.

## Variant B


Family B = conservative evolution. The sheet is already a correct kit reuse (audit: no P0).
Goal: fix the audit's P1/P2 **inside existing kit params**, change no layout concept, no new surface.

## Plan → review-against-brief (frontend-design)

- **Tokens:** fixed brand, light-only. No `--p-*`. All colour via `--c-*`. Nothing to invent.
- **Type:** Cairo + `TS` ladder. Title `TS.bold18`, subtitle `regular13`, labels `semi13`, value body.
- **Layout:** `AppBottomSheet` (drag handle → header title+subtitle → scroll body → footer) over a
  dimmed `/settings` host (app bar «الإعدادات» + shop card + preferences card). Same shape as the
  shipped sheet; no new surfaces.
- **Principles:** scannability + speed at the counter; the only *change* is context (subtitle),
  density (3-line address), and input affordances (phone hint, field chain). All shipped params.

Review vs brief: no generation tells — the subtitle is a real sentence, not an ALL-CAPS eyebrow; no
middle-dot chains; no numbering; one shadow level (the sheet). The sheet shape is the shipped one, as
family B requires — "distinctiveness" is deliberately spent on nothing here; recognisability is the
deliverable.

## Fixes applied (map to audit)

| audit | fix | param |
|---|---|---|
| P1 #1/#2 | subtitle «الاسم والتليفون والعنوان بيظهروا في الفاتورة» | `AppBottomSheet.subtitle` |
| P2 #3 | address `minLines:1, maxLines:3` — rests at one line (48px), grows to two at 1.3× with no clip; realistic comma-separated address (no spaced em-dash tell) | `CustomTextInput` |
| P2 #5 | phone `hint '010 1234 5678'`, LTR, left-aligned per kit | `CustomTextInput.hint` |
| P2 #4 | field chain name→phone→address→submit | `textInputAction` (noted; not visual) |
| P2 #6 | keep `fieldRequired` «مطلوب» shared (directions invariant) | — |

## Kit fidelity (family B = exactly what ships)

Verified every sheet element against the kit sources, not just the copy:
- field label → `field_label.dart` `TS.medium12` (12px/500) in `onSurfaceVariant`; required `*` same weight, `AppTone.danger.colors.color` (red700).
- «اختياري» → the real `FieldLabel` renders `CustomBadge(tone: AppTone.neutral)`; the kit has no outline variant (products §2), so it is the soft pill — `neutral.container` = grey050 fill, `neutral.onContainer` = grey950 ink, `TS.semi11`, pill radius, **no border**. Removed the bordered pill I first drew.
- error text → `light_theme` `errorStyle: TS.regular11` (11px/400) red700, **no leading glyph** (`InputDecoration.errorText` is plain text). Removed the `circle-alert` icon.
- phone alignment → **primary source overrides the audit note.** `custom_text_input.dart` sets `textAlign: TextAlign.left` for `TextDirection.ltr`, so the phone aligns **left** in the shipping kit (the audit's "aligns to page start/right" is contradicted by the code). Kept it left; digits stay LTR-isolated.
- dimmed host → mirrored the family-B settings sibling (`QuantityStepper size:32` on the threshold row, `useRootNavigator:true` sheet covers the bottom nav — none drawn).

## States
- **populated** — seeded shop: «محل الجنزوري للزيوت», phone «010 1234 5678», 2-line address. Footer «حفظ» live.
- **validation** — name cleared → red field + «مطلوب»; phone empty shows the hint cue. Save pressed.

## Iterations

- **iter 1** — Rendered populated + validation + 1.3×. Saw: sheet faithful to the shipped kit
  (drag handle → title + new subtitle → 3 fields → full-width «حفظ»), host card RTL-correct (leading
  store icon at start/right, disclosure chevron at end/left), «اختياري» pills verified against the real
  `FieldLabel` (`CustomBadge tone: AppTone.neutral` — shipped, not invented), phone hint visible in
  validation, 3-line address area survives 1.3× (wraps to 2 lines, no overflow). One fidelity drift:
  validation drew a `circle-alert` glyph before «مطلوب», but the kit renders `InputDecoration.errorText`
  as plain red text (`light_theme errorStyle`, no icon). Changed: removed the error glyph so the field
  matches the kit exactly. Re-rendered — clean, no PROBLEMS.
- **iter 2** — Fidelity pass against the kit sources (table above). In iter 1's render the label read too
  heavy/dark vs `TS.medium12`, «اختياري» was a bordered pill instead of the neutral soft `CustomBadge`,
  error was 12px, the address area was locked to a 2-line (72px) min, and the address used a spaced em-dash
  (a template tell). Checked the audit's "phone aligns right" claim against `custom_text_input.dart` → the
  code aligns LTR text left, so kept it left (primary source over the audit note). Changed: label
  12px/500/onSurfaceVariant, required `*` 500, neutral soft badge (no border), error 11px/400 no glyph,
  address `min-height:48px` growing with a comma-separated realistic address, and the dimmed host's
  threshold row now uses the family-B stepper. Re-rendered populated + validation + 1.3× — clean, no
  PROBLEMS; the address rests on one line and grows to two at 1.3× with «حفظ» intact. Stopped at 2.


## Variant C


Skills: frontend-design:frontend-design, design:ux-copy.

## Plan → review-against-brief (frontend-design)

**Subject:** the shop-identity editing sheet, drawn over the family-C settings hub (dimmed).
Brand is fixed (Cairo, blue600, light-only, Latin digits, «ج.م»); the free axis is **IA +
interaction**, not colour/type. So "distinctiveness" here = the family-C host behind the scrim,
not a new look on the sheet. The scope note is explicit: **same sheet shape** as a/b (AppBottomSheet
+ CustomTextInput + FormFooter default primary). The bold bet lives in the hub, not this sheet.

**Tokens:** code `--c-*` only; text rem, else px; cards = `--c-card` + 1px `--c-outline-variant`.
No `--p-*` needed.

**Type:** Cairo. Sheet title bold 1.125rem; subtitle regular 0.75rem onSurfaceVariant; field
labels semi 0.875rem; inputs 0.9375rem; footer button bold 1rem.

**Layout (host = family-C settings, dimmed):**
```
[appbar  الإعدادات                      ]
[SectionHeader  بياناتك                 ]
[DataSafetyHero  ✓ بياناتك محفوظة       ]   success tint, status is the hero line
[         آخر نسخة: امبارح 9:12 م        ]   separate line, no middle-dot chain
[   نسخ دلوقتي        استرجاع نسخة        ]
[ExportIntentRow  تصدير Excel         ›  ]   one row (collapsed 5-button block)
[SectionHeader  محلك                    ]
[shop row  محل الجنزوري… / phone / addr ›]   ← the row this sheet opens from
[SectionHeader  تفضيلات                 ]
[ language · currency · threshold rows  ]
---- scrim 45% ----
[sheet: handle]
[بيانات المحل]
[الاسم والتليفون والعنوان بيظهروا في الفاتورة]
[ اسم المحل *            محل الجنزوري… ]
[ التليفون  اختياري   010 1234 5678  (LTR)]
[ العنوان   اختياري   3-line          ]
[            حفظ  (full-width primary) ]
```
Content right-aligned (RTL); amounts/phone bidi-isolated; back glyph not present in a sheet.

**Review vs brief / generic tells:** no ALL-CAPS eyebrow (SectionHeader is sentence-case Arabic
label + hairline), no 01/02 numbering, no middle-dot meta chain (hero splits status and «آخر نسخة»
onto two lines — the directions' explicit fix), no gradient/emoji. The sheet is deliberately NOT
re-skinned — reusing the shared kit is the brief's instruction, and spending boldness on the hub
(not the leaf sheet) is the single-bet discipline. Default primary «حفظ», not a toned/stacked
footer (that mechanism is for restore-confirm, not this non-destructive save).

**ux-copy decisions:**
- subtitle «الاسم والتليفون والعنوان بيظهروا في الفاتورة» — closes audit P1 #1+#2 (the silent
  cleared-field = dropped-from-invoice loss) in the shop's register, copy-only.
- phone hint «010 1234 5678» (audit P2 #5), Latin, LTR.
- validation: keep shared `FieldError.required` → «مطلوب» (invariant: keep fieldRequired shared;
  do not ripple the enum). Red700 ink.
- footer «حفظ» (save ARB), active-voice, matches the «اتحفظت بيانات المحل» success toast.

## States: populated, validation.

## Flutter mapping (not drawable statically)
- `textInputAction` chain: name `.next` → phone `.next` → address `.done` → `cubit.submit` (audit P2 #4).
- Optional marker = real kit `FieldLabel(isOptional)` → `CustomBadge(tone: AppTone.neutral)` (soft neutral
  chip, NOT an outline pill); drawn here as the soft grey `.opt` chip to match.
- Sheet uses `useRootNavigator: true` (`app_bottom_sheet.dart:182`), so the scrim covers the whole
  screen incl. the bottom nav → nav drawn dimmed under the scrim.
- Host = family-C hub (settings/settings variant-c had CSS but empty sections; rebuilt from its classes):
  three `SectionHeader` groups بياناتك/محلك/تفضيلات, DataSafetyHero leads, ExportIntentRow collapses the
  5-button block. The shop row under «محلك» is what opens this sheet.
- Class collision avoided: hero buttons `.hbtn`, footer `.save` (not the shared `.btn`).

## Iterations
- **iter 1** — rendered populated + validation + 1.3×. Host reads clearly as C (backup hero leads the
  «بياناتك» group, success «بياناتك محفوظة» + «آخر نسخة: امبارح 9:12 م» on separate lines, export
  collapsed to one row). Sheet faithful to the shared kit: subtitle closes P1 #1/#2, phone hint + LTR
  closes P2 #5, 3-line address box closes P2 #3. Validation: empty name, red700 border + «مطلوب» with
  circle-alert, phone shows the hint. **1.3×:** «حفظ» stays visible (sheet-body scrolls), subtitle + address
  both wrap cleanly to two lines, hero still visible above the sheet. No render PROBLEMS, no overflow.
- **iter 2** — kit-fidelity pass (3 contradictions with the real kit I'd read):
  - field labels were B's 0.8125rem/600/onSurface → set to `FieldLabel`'s `TS.medium12` (0.75rem/500/
    onSurfaceVariant); `*` weight 500. Audit confirms grey500 on white ≈4.8:1.
  - error line had a `circle-alert` glyph, but `light_theme.dart:122` draws `errorStyle` text-only
    (`TS.regular11` danger) → dropped the icon, «مطلوب» now 0.6875rem red700 text + the 1.5px red border.
  - address box faked `minLines:2` (72px) → 48px growing; lengthened the address so it wraps to two lines
    at 1.3× (box grows), proving P2 #3. Same address in the host «محلك» row.
  - dropped the invented «للعرض» currency chip → muted dead-end row, no chevron (matches the plan).
    «للمنتجات الجديدة · بالجراكن» kept — it's the real ARB `settingsMinSealedHint`, not a decorative chain.
  - Re-rendered populated/validation + 1.3×: clean, «حفظ» stays visible, labels lighter, address grows. Ship.
