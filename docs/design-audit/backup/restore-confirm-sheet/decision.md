# backup/restore-confirm-sheet — decision

Skills applied at decision: `design:design-critique`, `design:design-system`, `flutter-build-responsive-layout`.

## Rubric

UX judge scores hierarchy/brand/rtl/a11y/density; Flutter judge scores flutter_cost/perf.

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| a | 4 | 4 | 5 | 5 | 5 | 5 | 5 | **33** |
| b | 4 | 3 | 5 | 4 | 4 | 4 | 5 | 29 |
| c | 3 | 3 | 5 | 4 | 3 | 3 | 5 | 26 |

**Winner:** variant-a

## Justification

All three close the audit's P0/P1: one danger tone end to end, the data-loss line signalled by triangle-alert glyph + SemiBold weight (not colour alone, WCAG 1.4.1), and the wipe no longer a resting-thumb target or a blue-save look-alike. The split is on density, copy register and kit cost, and A leads both judges: it is the shortest, densest sheet, uses the correct Egyptian register «رجّع النسخة» matching the title «ترجّع النسخة دي؟» (B kept the MSA drift «استرجاع» that audit P2 flagged), and it is the cheapest change — `SheetHeader(tone:danger)` and `FormFooter(primaryTone:danger)` already settled in products §4 / sales §5. B and C both invent a stacked full-width footer no decided sibling screen uses, and C adds a feature-local `DecisionFactHero`, a byte→«ميجا» formatter and a hero line («آخر نسخة: {when}») that is false whenever the owner restores a non-newest copy.

**Handoff — drop `swapOrder`.** The group already shipped side-by-side danger-primary-right for the equally irreversible expense-delete confirm (sales §6). A's swapOrder puts the red button on the left here only — a muscle-memory inconsistency on the app's most dangerous action. Ship A with the plain side-by-side `FormFooter(primaryTone: danger, secondaryLabel: «إلغاء»)`, identical to expense-delete. That makes the backup confirm a true zero-new-footer-param screen.

**Graft from C:** use `AppIcons.restore` as the header glyph (not triangle-alert), so triangle-alert stays unique to the inline pending line — the red triangle then means "data loss" and nothing else. (Skip C's hero, size formatter and stacked footer.)

## Flutter mapping (winner)

`showAppBottomSheet<bool>(useRootNavigator: true)` →

```
AppBottomSheet(
  tone: AppTone.danger,
  icon: AppIcons.restore,                 // graft from C: reserve triangle-alert for the pending line
  title: restoreConfirmTitle,             // «ترجّع النسخة دي؟» (ARB, kept)
  subtitle: AppFormat.backupDayTime(copy.createdAt),   // «النهارده 2:14 م»
  child: Column(crossAxisAlignment: start, children: [
    Text(restoreConfirmBody, TS.regular13 / onSurfaceVariant),   // ARB, kept
    if (pending) Row(spacing: s8, children: [
      Icon(AppIcons.warning, size: 18, color: danger.ink),
      Expanded(Text(restoreConfirmPending, TS.semibold13 / danger.ink)),  // ARB, kept
    ]),
  ]),
)
FormFooter(
  decorated: false,
  primaryTone: AppTone.danger,
  primaryLabel: restoreConfirmAction,     // «رجّع النسخة» — new ARB (P2)
  onPrimary: () => pop(true),
  secondaryLabel: cancel,                 // «إلغاء» (ARB)
  onSecondary: () => pop(false),
)   // plain side-by-side, secondary at start/right — no swapOrder (matches expense-delete §6)
```

Reuse from `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets/`:
- `app_bottom_sheet.dart` — `AppBottomSheet` + `SheetHeader` + `SheetDragHandle`; `tone`, `subtitle`, `icon` all exist.
- `form_footer.dart` — the side-by-side primary + ghost branch already exists; `primaryTone` already decided (products §4 / sales §5). No `swapOrder`, no `stacked`.
- `custom_elevated_button.dart` — `filled` + `tone: danger` gives red600 fill / white (~4.8:1 AA) for free.

New shared: none to the footer (drop swapOrder). New ARB: `restoreConfirmAction` «رجّع النسخة» (one key). `--p-*` proposals: none — triangle-alert (e193) and restore (e148) are existing `AppIcons`; all colours via existing `--c-*`.

Edit site: `lib/features/backup/.../restore_confirm_sheet.dart`. No new widget.

Open across all three variants: none renders `pending:false` (the reversible restore, same sheet minus the pending line) — the brief's "every state" wants it; docked equally, no effect on ranking.

**Estimated effort: S.**
