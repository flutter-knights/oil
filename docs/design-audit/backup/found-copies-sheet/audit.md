# Audit — backup / found-copies-sheet (في نسخ على الحساب ده)

`showFoundCopiesSheet` → `AppBottomSheet` (title, `AppIcons.backup`, `AppTone.info`) over a dimmed
settings; one grey body line + `FormFooter(decorated:false)` with two 50/50 xl buttons: primary filled
«استرجاع نسخة» → pop(true), secondary ghost «نسخ الموبايل ده» → pop(false). Barrier tap = cancel.

**No `before/` images; `figma_frame` = "—". Audited from code.** Scope-note copy
(«لقينا نسخة احتياطية» / «استرجاع آخر نسخة» / «ابدأ من جديد») is **not** shipped; this audit quotes the
real ARB. Light theme only.

## P0
_None._ Body `onSurfaceVariant` (grey500) on the white sheet (`light_theme.dart:155`) is ~4.8:1 — passes.

## P1
| # | Issue | Evidence | Fix |
|---|---|---|---|
| 1 | The overwrite path gets no danger framing. «نسخ الموبايل ده» uploads the fresh phone; a 4th copy prunes the oldest real backup (`backup_remote_data_source.dart:55-57`, `keptCopies=3` `backup_repository.dart:10`). Repeated, it erodes the shop's history off Drive — yet the sheet is `AppTone.info` with the only warning in grey `regular13`. | `found_copies_sheet.dart:25,35-38` | Raise the consequence: warning tone or a danger-ink line on the overwrite, like the sibling. |
| 2 | **Inconsistent with sibling.** `restore_confirm_sheet.dart:27` uses `AppTone.warning` + body in `AppTone.danger.colors.color` (red700, :48) for an equally consequential overwrite; this sheet, which can discard real copies, uses plain info. | both files | Match the escalation pattern the backup feature already set. |
| 3 | Equal 50/50 weight hides which button is safe. Both are xl, both full-width `Expanded` (`form_footer.dart` secondary branch); the ghost «نسخ الموبايل ده» reads as co-equal to «استرجاع نسخة», not as the riskier choice. | `found_copies_sheet.dart:28-32` | Keep ghost styling but let copy + tone carry the asymmetry (see P1-1). |
| 4 | The decision fact is buried. `when` (e.g. «امبارح 2:14 م») — the one thing that tells the owner if the copy is worth restoring — sits mid-sentence in grey body, same weight as the consequence clause. | `app_ar.arb backupFoundBody` | Lift «آخر نسخة: {when}» to a bold `onSurface` line; keep the consequence as a secondary line. |

## P2
| # | Issue | Evidence | Fix |
|---|---|---|---|
| 5 | No year in `when`. `relativeDay` falls back to `dayMonth` (no year, `relative_day.dart`); a copy from last year reads «15 سبتمبر» — looks recent. | `backup_text.dart`, `relative_day.dart` | Show the year once the date isn't this calendar year. |
| 6 | Title/body number mismatch: title plural «في نسخ…» but body shows only the newest one («آخر نسخة…»); primary «استرجاع نسخة» opens a chooser the body never hints at. | `app_ar.arb backupFoundTitle/Body/Restore` | Align — e.g. title «لقينا نسخك القديمة» and let the primary name the chooser step. |
| 7 | Two ~170px half-width xl buttons at 1.3× text may wrap «نسخ الموبايل ده» (13 chars, `TS.bold15`→~19.5px). Verify in the variant render. | `form_footer.dart` xl, `custom_elevated_button.dart:12,46` | Allow a stacked footer or shorter verb at scale. |
| 8 | Bidi: `{when}`'s Latin-digit time «2:14 م» is interpolated raw into the Arabic sentence with no isolate. | `backupFoundBody` | Wrap `when` in `<bdi>` / `AppFormat.isolate`. |
| 9 | No explicit cancel. Dismiss is barrier-only (`showClose` default false, no `onClose`); on a first-install moment a shopkeeper may not know tapping outside backs out. | `app_bottom_sheet.dart` SheetHeader | Consider a close X or an «إلغاء» affordance. |

## UX-copy (design:ux-copy)
- «نسخ» is a noun in the title and a verb in the button — a reader can't tell «نسخ الموبايل ده» is a
  destructive action. Make the verb unambiguous and name the effect, e.g. «ابدأ بالموبايل ده (هتمسح القديمة)»
  — never a bare «ابدأ من جديد» that hides the overwrite.
- «نسخه هتاخد مكان القديمة»: the referent of «نسخه» is unclear; prefer «النسخة اللي هتتعمل هتحل محل القديمة».
- Register is good Egyptian (matches «امبارح»، «آخر نسخة»); keep «استرجاع»، «نسخة».

## What works
- `Semantics(header:true)` on the title (`app_bottom_sheet.dart`), screen-reader correct.
- Both buttons are xl = 48dp (`custom_elevated_button.dart:12`); targets pass 2.5.5.
- Info icon on `blue100` container meets 3:1; tone matches the inventory row.
- Reuses the kit cleanly: `AppBottomSheet` + `FormFooter(decorated:false)`, consistent with other sheets.
- Latin digits in the time; RTL-correct via `EdgeInsetsDirectional` throughout.

## Skills used
design:design-critique · design:accessibility-review · design:ux-copy
