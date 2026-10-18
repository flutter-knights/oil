# backup/backup-card — decision

## Rubric (UX judge: hierarchy/brand/rtl/a11y/density · Flutter judge: flutter_cost/perf)

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| a | 2 | 3 | 3 | 2 | 5 | 3 | 5 | 23 |
| b | 3 | 5 | 4 | 4 | 4 | 5 | 5 | **30** |
| c | 4 | 2 | 4 | 4 | 3 | 2 | 5 | 24 |

**Winner:** variant-b

## Justification

Highest total (30/35) and both judges recommend it. `settings/settings` is decided (winner
**variant-b**), and B's builder reused settings-b's context cards — so B is the only backup card
that is consistent with the shipped hub and drops into `SettingsView.extraCards` unchanged. C's
family-C restructure (three groups, backup above the shop card, export drill-in) and A's dense board
both contradict the decided hub. B also closes every audit finding (P1-1 linked≠unlinked, P1-2
soft-info pending line, P2-3 status-tinted icon, P2-4 promoted last-backup, P2-5 gated note, P2-6
isolated «Google Drive») at the lowest blast radius. A ranks last on hard grounds: it reuses home's
solid-blue `BackupStatusChip` in the app bar, which reassures while the card says pending — reopening
the exact P1#2 bug this audit exists to fix — plus sub-48 targets and a wrapping phone number. C has
the best hierarchy but diverges most and is the costliest (L). (The judges scored before the settings
decision existed, so B's consistency credit is understated, not overstated.)

**Graft from a runner-up:** B's one real flaw — the honest pending line sits in an 11px
`CustomBadge` (TS.semi11 floor) while the reassuring «آخر نسخة» is promoted to semi14, half-inverting
P2-4. Apply A/C's status ordering: render the pending caveat **«في تغييرات لسه ما اتنسختش»** first at
`TS.semi14` in the info-ink, and demote «آخر نسخة: …» to `TS.regular12`. Zero-cost, same-file.
Also carry C's three-state honesty: draw the resting **linked-ok** (`.bk-line.success`) state that is
CSS-only in B, and note the group gap — none of the three drew offline+pending (warning), failed
(danger) or the busy spinner.

## Flutter mapping (winner)

Lands in `SettingsView.extraCards` unchanged; all changes in `backup_card.dart` + 3 ARB keys.

**Widget tree**
```
SectionCard                                             (core/widgets/section_card.dart)
  Column(spacing s8)
    Row
      Icon(AppIcons.backup, size 22, color = status lineColor)   // P2-3: grey unlinked / info-blue pending
      Expanded → Column
        Semantics(header: true) Text(backupTitle, TS.bold15)     // «النسخ الاحتياطي · <bdi dir=ltr>Google Drive</bdi>»  P2-6
        status block (per state, below)
    _BackupButtons(LayoutBuilder Row→Column reflow)              // tonal-info primary + ghost restore

  // status block — GRAFT applied (A/C ordering):
  unlinked → Text(backupConnectHint, TS.semi14)                  // explainer, P1-1
  pending  → Column[ Text(backupPendingLine, TS.semi14, info ink),   // honest caveat FIRST  P1-2 + P2-4
                     Text(backupLast,     TS.regular12) ]
  ok       → Text(backupLast, TS.semi14, success ink)            // resting linked-ok (draw it — B had CSS-only)
  if linked → Text(backupNote, TS.regular12)                     // note gated to linked  P2-5
```

**Kit widgets to reuse** (`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets`)
- `section_card.dart` — card shape.
- `custom_elevated_button.dart` — `ButtonVariant.tonal` «نسخ دلوقتي» / «اربط Google Drive», `ButtonVariant.ghost` «استرجاع نسخة».
- `custom_badge.dart` — soft `CustomBadge(tone, solid: false)` (= `tone.container` fill + `tone.onContainer` ink); after the graft the pending line is a plain tinted `Text`, badge optional.
- theme: `app_tone.dart`, `app_icons.dart`, `color_scheme.dart`, `typography_styles.dart`.
- Row→Column reflow already lives in `backup_card.dart` — add `backupConnect` to `_leastButtonWidth`'s measured labels so unlinked reflows on the right word.

**New components:** none.

**--p-\* proposals:** none (code tokens only; info ink = `--c-primary-ink` = `info.onContainer` = blue700).

**New ARB keys (3):** `backupConnect` «اربط Google Drive» (keep «Google Drive» joined with U+00A0 since the label splits on space; add to `_leastButtonWidth`), `backupConnectHint` (unlinked explainer — no account/email/schedule wording, spec D2 holds), `backupPendingLine` «في تغييرات لسه ما اتنسختش». Keep shipped «نسخ دلوقتي» (not scope's «انسخ الآن», per audit).

## Estimated effort: S
