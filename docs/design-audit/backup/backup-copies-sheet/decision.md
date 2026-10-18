# Decision — backup/backup-copies-sheet

A restore picker: a modal bottom sheet over dimmed `/settings` listing the ≤3 Google Drive copies to
restore from. Two judges scored: UX first (hierarchy, brand, RTL, a11y, density), then Flutter
(flutter_cost, perf).

## Rubric

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---------|:---------:|:-----:|:---:|:----:|:-------:|:------------:|:----:|:-----:|
| a | 5 | 5 | 4 | 5 | 5 | 5 | 5 | **34** |
| b | 4 | 4 | 4 | 2 | 4 | 4 | 5 | 27 |
| c | 3 | 4 | 3 | 2 | 3 | 2 | 5 | 22 |

(hierarchy/brand/rtl/a11y/density = UX judge; flutter_cost/perf = Flutter judge.)

**Winner:** variant-a

## Justification

Variant A «لوحة واحدة» wins on both judges and on the deciding axes — accessibility and kit precedent.
It is the only variant where each row is exactly one interactive element (the whole row is a button),
no target drops under 48px, and the verb «استرجاع» sits where the chevron was, so one glance gives one
verb. Its hierarchy is cleanest: time as hero, size as a quiet subtitle, verb in primary ink. It keeps
the real flow untouched (empty stays a host snackbar — the sheet never opens, matching
`backup_card.dart` today) and closes all six audit findings in markup, including the SR label «استرجاع
نسخة {day} {time}». It is also the cheapest to ship (pure kit + small additive deltas). B ships two
sub-48px targets (36px restore button, 36px snackbar ✕) and keeps a redundant chevron beside the
button, contradicting the debts §1 whole-row-tap precedent. C carries a WCAG 4.1.2 nested-interactive
fail (a `<button>` inside `role=button`), splits «11:05» from «ص» at 1.3×, invents copy, and changes
the flow so empty opens the sheet — the costliest to build.

**Graft from a runner-up:** none of the three drew the required `loading` state (brief rule 2). Fold in
B's `choosing` host — the card's «استرجاع نسخة» button spinning while the restore runs — as the winner's
loading state. Also apply A's two ship fix-ups: switch the empty snackbar's physical `padding:4 4 4 16`
to logical (rule 6), and add that loading state.

## Flutter mapping (winner — variant A)

Paths under `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib`. Sheet + card live in
`features/backup/view/widgets/{backup_copies_sheet,backup_card}.dart`.

Widget tree:

```
showModalBottomSheet → AppBottomSheet(title: «اختار نسخة»,
                                      icon: AppIcons.restore, tone: AppTone.info)
  └ DividedList(children: [
       for each BackupCopy (newest first, keptCopies cap):
         AppListTile(
           title:    backupWhen «النهارده 2:14 م»   (bdi time, hero),
           subtitle: «2.4 ميجا»                     (size, quiet),
           trailing: Row[Icon(AppIcons.restore), Text(«استرجاع», primary-ink)],
           showChevron: false,
           onTap: → restore-confirm sheet,
           semanticLabel: «استرجاع نسخة {day} {time}»,
         ),
    ])
empty: host /settings + CustomSnackBar.showInfo(«مفيش نسخ على حساب جوجل ده»)  // sheet never opens
loading (graft from B): host backup card in `choosing` — «استرجاع نسخة» button spins
```

Kit widgets to reuse (paths under `lib/core/widgets`):
- `app_bottom_sheet.dart` — `tone:` param already exists.
- `divided_list.dart` — add a borderless flag, or use `Column + Divider`; it currently wraps a bordered
  `SectionCard`.
- `app_list_tile.dart` — `subtitle`, `trailing`, `showChevron:false` all exist.
- `custom_snackbar.dart` — add a `showInfo` static over the existing tone-parameterised `_show`.

New components / deltas (all small, additive):
- `CustomSnackBar.showInfo(tone: AppTone.info, icon: AppIcons.info)` — info-tone empty snackbar (audit #5).
- `AppFormat` byte formatter → «2.4 ميجا» + one ARB size string (`BackupCopy.size` already holds bytes,
  audit #2).
- `AppIcons.info` entry (Lucide info).
- `AppListTile.semanticLabel` applied with `ExcludeSemantics` so the label doesn't fold under
  `MergeSemantics` (audit #3).
- Call-site: `AppBottomSheet` icon `tone: AppTone.info` (audit #4); `trailing` text + `showChevron:false`
  (audit #1).

**--p-\* proposals:** none. Every colour maps to an existing `--c-*` code token.

## Estimated effort: S
