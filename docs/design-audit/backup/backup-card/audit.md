# Audit — backup / backup-card (النسخ الاحتياطي · Google Drive)

Card inside `SettingsView.extraCards`, first extra card. Audited from code + `tokens.md` —
**no `before/` directory exists** (no Figma frame, no emulator capture), so all evidence is the
widget source. Light only. RTL Arabic, no currency.
Files: `backup_card.dart`, `backup_text.dart`; composes `SectionCard` + `CustomElevatedButton`.
Judge it as the first card under the settings preferences card and above export's card, on the
grey page (`#F5F7FA`); its state is the real app-scoped `BackupCubit`, not a mock.

## P0 — blocking
None. Contrast and tap targets pass (see Accessibility).

## P1 — fix before ship

| # | Axis | Finding | Evidence |
|---|------|---------|----------|
| 1 | hierarchy / UX | **The card never signals linked vs unlinked.** `state.linked` is in `buildWhen` but unused in `_BackupBody` (only `health` branches the status line). An unconnected shop sees status «لسه ما اتعملتش نسخة», two action buttons, and a footnote already promising connected behaviour («بيحتفظ بآخر 3 نسخ…»). Tapping «نسخ دلوقتي» runs a probe then pops Play's account picker/consent (spec D2, `backup_cubit.dart:47-61`) — not silent, but the label and card copy never tell the owner the first tap *connects Google Drive*. A first-run connect framing (or «اربط Google Drive») would fix it and does **not** conflict with D2: it relabels the first backup, it does not add account UI. | `backup_card.dart:64-70` (buildWhen), `:132-157` (switch uses `health`, never `linked`), `:208-222` (buttons); no `backupConnect` in `app_ar.arb`; spec D2 §51-59 |
| 2 | status / copy | **Online + pending reads as fully backed-up.** When unsaved changes exist but the net is up (`health.ok, pending:true`), the switch falls through to the green success line «آخر نسخة: …» — no hint the latest sales aren't copied yet. Only `offline && pending` surfaces «هيتنسخ…». This is the one state where the card tells the owner their data is safe when it isn't. An info-tone line «في تغييرات لسه ما اتنسختش» closes it. | `backup_card.dart:143-155` (offline-only pending branch; ok+pending hits the `lastBackupAt?` success case); `backup_state.dart:26` (`pending`) |

## P2 — polish

| # | Axis | Finding | Evidence |
|---|------|---------|----------|
| 3 | consistency | **Leading icon is a fixed success-green in every state.** `Icon(AppIcons.backup, color: AppTone.success.colors.color)` matches the sibling identity colour (export card also leads with `AppTone.success`), so it's intentional at rest — but it stays green even when the line is danger-red «آخر محاولة نسخ ما نجحتش» or warning-amber «هيتنسخ…». Tint it with the already-computed `lineColor` so the icon stops contradicting the status. | `backup_card.dart:167-170` (hardcoded), `:132-157` (`lineColor`); sibling `export_card.dart:107` (`tone: AppTone.success`) |
| 4 | hierarchy / density | The status line — the one fact owners check — is `TS.medium12`, same size as the footnote and under a `bold15` title. The card leads with chrome over state. Promote the status line (size/weight), demote the note. | `backup_card.dart:183` (medium12), `:190-191` (note regular12) |
| 5 | consistency | Footnote «بيحتفظ بآخر 3 نسخ · بيكمل لوحده أول ما النت يرجع» shows unconditionally, including before any link — content presumes #1's linked state. Gate it to linked once the split lands. | `backup_card.dart:190-191` |
| 6 | RTL / bidi | Title «النسخ الاحتياطي · Google Drive» is a static ARB literal, so Flutter's bidi renders the trailing Latin run correctly — no bug today. Flagged only as the one mixed-script string not wrapped in `AppFormat.isolate` (`localization.md:87`); worth isolating «Google Drive» if the separator ever moves inline. | `backup_card.dart:179`; `app_ar.arb` backupTitle |

## Microcopy (Egyptian register — current strings are on-voice, keep them)
Keep «نسخ دلوقتي», «استرجاع نسخة», «لسه ما اتعملتش نسخة», «هيتنسخ أول ما النت يرجع»،
«آخر محاولة نسخ ما نجحتش» (`app_ar.arb`). Scope's «انسخ الآن» should **not** replace the shipped
«نسخ دلوقتي». New copy proposed above keeps the register: «اربط Google Drive» (#1) and the
pending-online line «في تغييرات لسه ما اتنسختش» (#2).

## Accessibility (WCAG 2.1 AA) — clean
| Check | Result |
|---|---|
| Status-line contrast | green700/amber700/red700/grey500 on white card — all ≥4.5:1 (700 inks, `theming.md:121`). Pass |
| Button contrast | tonal-info blue700 on blue100; ghost/restore grey950 on white (`light_theme.dart:68`). Pass |
| Touch target | visual 40dp, `MaterialTapTargetSize.padded` → 48dp hit area (`light_theme.dart:62,74`; `widgets.md:66`). Pass |
| Not color-only | each state has distinct text, covering color-blind users — except the icon (#3), the lone color-only signal. |
| Text scale 1.3 | buttons reflow Row→Column via LayoutBuilder (`backup_card.dart:224`); title/line wrap in `Expanded`. Pass |
| Semantics | title `header: true` (`:177`); button spinner carries `semanticsLabel` (kit). Pass |
| Digits | time/day via `AppFormat` → Latin digits «النهارده 2:14 م». Pass |

## What works
- Tones map straight to `AppTone`; status inks are the correct 700 shades, no hardcoded hex.
- Reuses `SectionCard` + `CustomElevatedButton` — consistent with sibling settings/export cards.
- Clear primary/secondary split: tonal-info «نسخ دلوقتي» vs neutral-outlined «استرجاع نسخة».
- Per-button spinners (`_backUpRuns`/`_restoreRuns`) + `isBusy` disable — honest loading states.
- Robust text-scaling reflow and `header`/spinner semantics already in place.
- Egyptian-Arabic voice throughout, matching «النهارده»/«خالصة» elsewhere.

## Skills used
design:design-critique · design:accessibility-review · design:ux-copy
