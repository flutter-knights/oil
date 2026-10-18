# Decision — backup / found-copies-sheet (في نسخ على الحساب ده)

| Variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | **Total** |
|---|---|---|---|---|---|---|---|---|
| a | 5 | 5 | 4 | 4 | 5 | 4 | 5 | **32** |
| b | 3 | 5 | 5 | 3 | 4 | 4 | 5 | **29** |
| c | 4 | 2 | 4 | 4 | 3 | 2 | 4 | **23** |

UX judge scores hierarchy/brand/rtl/a11y/density; Flutter judge scores flutter_cost/perf. Both judges independently recommend **a**.

**Winner:** variant-a

## Justification

Variant A is the only variant that resolves every P1 while staying inside the already-consolidated shared kit. The decision fact is lifted to a bold `onSurface` line «آخر نسخة: امبارح 2:14 م» with «2.4 ميجا» reassurance, {when}/size isolated in `<bdi>` (P1-4, P2-8). A danger-container `CalloutPanel` (glyph + SemiBold red700 ink, not colour-only) escalates the overwrite directly above the footer, matching the sibling restore-confirm pattern the audit demanded (P1-1/P1-2). Its footer — wide filled «استرجاع نسخة» primary + intrinsic-width danger-text «نسخ الموبايل ده» secondary — is a 1:1 use of the decided sales §5 `FormFooter` extension, so P1-3 (make the safe action dominant) is solved with zero new kit. B and C both invent a new stacked/tone-ordered footer mode no prior component defines, and C is further held back by a hard-rule violation (raw-rgba large-blur box-shadow on the sheet, rules 3 & 9) plus the heaviest Flutter cost (new widget, byte formatter, two new icons, host redesign) and an over-engineered size pill.

**Graft from a runner-up:** take B's imperative overwrite verb that names the effect — replace «نسخ الموبايل ده» with «انسخ الموبايل ده بدل الأقدم» (the one open ux-copy item A left; a one-word ARB change). Because the corrected ~27-char label will not sit beside «استرجاع نسخة» at 1.3×, the footer should then adopt the stacked-by-tone `FormFooter` mode B/C and restore-confirm share (danger-text on top, safe filled primary at the thumb). Also switch A's close-X physical negative margin to a logical inset for RTL.

## Flutter mapping (winner — variant A)

Widget tree:
```
showAppBottomSheet → AppBottomSheet(
  title: l10n.backupFoundTitle «في نسخ على الحساب ده»,
  icon: AppIcons.backup, tone: AppTone.info, showClose: true,
  footer: FormFooter(decorated: false, …))
  child: Column(crossAxisAlignment: .start, spacing: AppSpacing.s12)[
    Wrap[ Text(«آخر نسخة: » + <bdi>{when}</bdi>, TS.bold16 / onSurface),
          Text(AppFormat.fileSize(latest.size) «2.4 ميجا», TS.medium13 / onSurfaceVariant, bdi) ],
    Text(restore-lead line, TS.regular13 / onSurfaceVariant),   // names the copy-chooser (P2-6)
    CalloutPanel(tone: AppTone.danger, icon: AppIcons.triangleAlert, title: overwrite-consequence),
  ]
```

Reuse unchanged (paths under `lib/core/widgets/`):
- `app_bottom_sheet.dart` — `AppBottomSheet` + `SheetHeader`, `showClose` already supported.
- `callout_panel.dart` — `CalloutPanel(tone: danger)` → title ink = `danger.onContainer` (red700).
- `custom_elevated_button.dart` — text variant already renders `colors.color` (red700) for the danger secondary.
- `form_footer.dart`, `app/theme/app_tone.dart`, `typography_styles.dart`, `core/utils/app_format.dart`.

New shared bits:
- `FormFooter` — the sales §5 `secondaryTone` + intrinsic-width (shrink-to-content) danger secondary, already planned in sales/_components §5.
- `AppFormat.fileSize` byte→«ميجا» formatter + one new ARB string; read `latest.size` (`BackupCopy.size` already exists).
- ARB: split `backupFoundBody` into fact / restore-lead / overwrite strings; relabel `backupThisPhone` to the effect-naming verb (graft above).
- Decision-stage: adopt the stacked-by-tone `FormFooter` mode once the longer overwrite label lands (shared with restore-confirm).

No `--p-*` proposals required. No sheet shadow, no blur.

**Estimated effort: M**
