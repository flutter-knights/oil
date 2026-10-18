# export/export-card — decision

## Rubric (UX judge: hierarchy/brand/rtl/a11y/density · Flutter judge: flutter_cost/perf)

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| a | 5 | 4 | 5 | 4 | 5 | 3 | 5 | **31** |
| b | 4 | 3 | 5 | 3 | 4 | 4 | 5 | 28 |
| c | 5 | 3 | 5 | 4 | 3 | 2 | 4 | 26 |

**Winner:** variant-a

## Justification

A takes it on the total (31), and the gap holds when the Flutter judge's four reasons for B are
checked against the *card* rather than the settings-A frame A was drawn in. Three fall away: the
placeholder phone «010 0000 0000» and the duplicate pill are settings-A host chrome (the card drops
into the decided settings-b host via `extraCards` whichever variant wins); the `s8`→`s12` gap is a
one-token change; and the "2 ARB keys vs 1" count equalises once B grafts A's per-button Semantics
label, which the Flutter judge wants anyway. The busy-state fix the UX judge credits A for is a shared
`CustomElevatedButton` change all three need, so it is neutral. Only the reflow point is real — A
deletes `_leastButtonWidth` + `LayoutBuilder` and hard-codes 3-across, borderline at 1.3× and
unverified at 2× — and that is a graft from B, not grounds to overturn 3 rubric points. A alone closes
**every** audit item: P1 (caption + «النهارده»/«الشهر ده» groups), P2-4 (tone-coloured spinner, tint
kept), P2-5 (per-button Semantics), and keeps the fastest one-tap inline export for an Operate-mode
counter. C is out: it rebuilds the hub into the settings-C sheet IA that `settings/settings/decision.md`
already **rejected** (winner settings-b), and a drill-in adds a tap to the daily task.

**Graft from a runner-up (B):** keep the shipped reflow. Do **not** ship A's fixed `Row`-of-`Expanded`
3-across; instead feed each scope group a `Wrap` driven by B's `LayoutBuilder` + `_leastButtonWidth`
column math (× `textScaler`, one shared column count both groups) so the trio/pair reflow 3→2→1 and
never clip. Also take B's worked-out `runSpacing` value (below).

## Flutter mapping (winner)

Lands in `SettingsView(extraCards:)` unchanged, below the decided backup-b card. All changes in
`export_card.dart` (+ `export_text.dart`) and one shared kit delta.

**Widget tree** (replaces `_ExportButtons`; `BlocListener` on `state.isBusy` gates all five, unchanged)
```
SectionCard                                              (core/widgets/section_card.dart)
  Column(crossAxisAlignment: stretch, spacing s12)
    SectionHeader(exportTitle «تصدير Excel», bdi)        (core/widgets/section_header.dart)
    Text(exportNote «كل زر بيعمل ملف Excel ويفتح المشاركة», TS.regular12, onSurfaceVariant)  // P1
    _ScopeGroup(label dayToday «النهارده», kinds: stock / shortages / customers)
    _ScopeGroup(label homeThisMonth «الشهر ده», kinds: sales / profits)

_ScopeGroup = Column(stretch, spacing s8)
  Text(scopeLabel, TS.semi12, onSurfaceVariant)          // reused ARB, not decoration
  LayoutBuilder → Wrap(spacing s12, runSpacing s4)       // KEEP shipped _leastButtonWidth × textScaler; one shared column count
    CustomElevatedButton(                                (core/widgets/custom_elevated_button.dart)
      width: each, variant: tonal, tone: success,
      icon: AppIcons.spreadsheet, isLoading: busy && kind==k,
      child: Text(label, maxLines: 1, overflow: ellipsis),
      semanticsHint: «تصدير {label} كملف Excel»)          // P2-5
```

**`runSpacing` — resolve the judges' conflict by the visual gap.** `ButtonSize.regular` is a 40dp
visual inside a 48dp padded tap box, so the box already adds ~8dp between rows. `runSpacing: s12` would
yield ~20dp vertical against a 12dp horizontal — the uneven grid P2-3 flags. Use **`spacing: AppSpacing.s12`,
`runSpacing: AppSpacing.s4`** (4 + 8 = 12 visual), matching the backup card's `s12` directly above.

**Shared kit delta (needed by A, B and C — flag at handoff, app-wide):** `custom_elevated_button.dart`
currently swaps the whole label for a bare `CircularProgressIndicator` that inherits
`progressIndicatorTheme.color` = blue600, and nulls `onPressed` → theme-default disabled grey. Change
(additive): keep the text label, move the spinner into the **leading (icon)** slot, and add per-tone
disabled background/foreground + a `tone.color` (green700) spinner so a busy tonal-success button stays
green-tinted. This also changes FormFooter save, backup and the shop sheet's loading look — call it out.
Known gap (non-blocking): A's busy accessible name is «جاري التحميل», which doesn't say which file is
building — acceptable, note it.

**Kit widgets to reuse** (`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets`)
- `section_card.dart` — card shape.
- `section_header.dart` — «تصدير Excel» (bidi-isolate «Excel»).
- `custom_elevated_button.dart` — `ButtonVariant.tonal` + `AppTone.success`, `AppIcons.spreadsheet`; plus the shared delta.
- theme: `app_tone.dart`, `app_icons.dart`, `app_spacing.dart`, `typography_styles.dart`, `color_scheme.dart`.

**Responsive note (flutter-build-responsive-layout):** keep decisions on `constraints.maxWidth` via the
shipped `LayoutBuilder`; `maxLines: 1` + the column reflow carry text-scale. **Verify the widest label
«المخزون» at 2×, not only 1.3×** (A's residual risk the UX judge flagged).

**New components:** none. **`--p-*` proposals:** none (code tokens only).

**New ARB keys (1):** `exportNote` «كل زر بيعمل ملف Excel ويفتح المشاركة» (mirrors `backupNote`). Scope
labels reuse `dayToday` / `homeThisMonth`; file labels and the busy name reuse existing strings; the
per-button Semantics hint is a format string over the file label, not a stored key.

## Estimated effort: S

Skills invoked (decision stage): `flutter-build-responsive-layout` (drove the reflow graft),
`design:design-handoff` (the mapping), building on `design:design-critique`, `design:design-system`.
