# Audit — sales/expense-sheet (مصروف جديد / تعديل المصروف)

`showModalBottomSheet` (`showAppBottomSheet`) over a dimmed Sales tab. New from the «مصروف» action,
edit by tapping an expense row. Fields: amount (whole ج.م, emphasized, required) · الوصف (optional) ·
«اتكتب قبل كده» chips · untitled hint. Footer: حفظ + حذف (edit only).
**No `before/` export and no Figma frame — audited from code; 0 image reads.**

Evidence: `lib/features/sales/view/widgets/expense_sheet.dart`, `.../view/sales_view.dart:262-265`,
`core/widgets/{app_bottom_sheet,form_footer,custom_elevated_button,custom_text_input,custom_snackbar}.dart`,
`l10n/arb/app_ar.arb`, `tokens.md`, `.claude/rules/widgets.md`.

## P0
None blocking. The `failed` toast is a root `Overlay` (`custom_snackbar.dart:64`, `rootOverlay: true`),
so it draws above the sheet — the error state is visible. Header is iconless like its peer input sheets
(shop, collection, sale_line all omit `icon:`), so that is consistent, not a defect.

## P1

| # | Area | Issue | Evidence | Fix |
|---|------|-------|----------|-----|
| 1 | a11y / destructive | «حذف» is a **ghost** secondary at **50% width**, equal visual weight to Save → easy mis-tap; `cubit.delete` fires instantly with **no confirm and no undo** (toast «اتمسح المصروف» has no action). widgets.md:25 — `tone` **never recolours ghost**, so this button *cannot* signal danger as built. | `form_footer.dart` secondary `Expanded`+`ButtonVariant.ghost`; `sales_view.dart:265` | Give the secondary a danger **text/tonal** variant (not ghost) via FormFooter; confirm via the existing destructive-confirm sheet pattern, or make the toast an undo. Label «حذف المصروف». |
| 2 | density / speed | No `autofocus` on amount and no `textInputAction` chain → keyboard doesn't open on launch and every expense costs extra taps. Counter-speed app. | `expense_sheet.dart:116-130` pass neither | Autofocus amount; amount→`next`→الوصف, الوصف→`done`→`submit`. |
| 3 | hierarchy / copy | Untitled hint is a loose `Text` at **column end** (line 138), detached from the الوصف field (line 125) it explains; the field itself has **no hint**, so a fresh install with no chips shows nothing to type. | `expense_sheet.dart:125,138` | Move the hint to the field's `helper:`; add `hint:` «مثلاً: إيجار، كهرباء، نقل» (scope's own examples). |

## P2

| # | Area | Issue | Evidence | Fix |
|---|------|-------|----------|-----|
| 1 | text-scale 1.3× | Edit footer is a 50/50 Row → «حفظ التعديل» can truncate; the subtitle (full `AppFormat.date` + clause) wraps. | `form_footer.dart` two-`Expanded`; `expense_sheet.dart:100-102` | Let Save keep the wider share; shorten subtitle (P2#2). |
| 2 | copy (ux-copy) | Subtitle «{date} · بيتسجل على اليوم المعروض» is abstract and long; the app already ships `relativeDay`. | `app_ar.arb` `expenseSheetDay`; `relative_day.dart` | «هيتسجل على النهارده / على امبارح» — shorter, house voice. |
| 3 | tokens | Money-frame suffix «ج.م» renders `TS.regular12` grey; spec is **SemiBold ~half** (22/11). | `custom_text_input.dart` `_Adornment` `regular12`; `tokens.md` money frame | Suffix SemiBold ~0.5× in onSurfaceVariant. |
| 4 | validation | Whole-ج.م only (`allowDecimal:false`) is never stated — «50.5» is silently stripped; «0» returns «رقم مش صحيح» (`fieldInvalidNumber`) not «مطلوب», which reads as a typo not a rule. | `custom_numeric_input.dart`; `enum_localization.dart:7-8` | Add helper «بالجنيه الصحيح»; keep whole-number messaging. |
| 5 | copy | «الوصف» invites a sentence, but entries are labels (إيجار، كهرباء، نقل). | `app_ar.arb` `expenseTitle` | Acceptable; «البيان» / «نوع المصروف» read more like a ledger tag. Keep «آجل/تحصيل/مصروفات» terms untouched. |

## RTL
Clean. Amount field forced `TextDirection.ltr` with digit grouping and «ج.م» on the end → reads
`1,200 ج.م` (number-then-currency). Latin digits via `ar`→`latn`. No chevrons. Date goes through
`AppFormat.date` (bidi-safe). No raw-hex or new-token risk in the kit.

## Accessibility notes
- Contrast OK: body/labels/hint are `onSurfaceVariant` grey500 on the **white** sheet = 4.84:1 (pass).
  Nothing uses a 600 fill as text here.
- Targets OK: fields emphasized padding, chips `materialTapTargetSize.padded`, buttons `size.xl` (48).
- Semantics OK: `FieldLabel.spoken` voices required/optional; header is `Semantics(header:true)`.
- Gap: no visible close affordance and no `showClose` — dismiss is scrim/drag only (matches peers; minor).

## What works
- Amount as the emphasized `bold22` field is the right primary focus; «ج.م» inline is correct.
- «اتكتب قبل كده» recent-title chips are a genuine speed win and reuse real data.
- Microcopy is solidly Egyptian: «اتكتب قبل كده»، «لو الوصف فاضي هيتسجل «مصروف»»، «اتسجل/اتمسح المصروف».
- CTA is verb-first and specific: «حفظ المصروف» / «حفظ التعديل».
- Reuses the kit end to end (AppBottomSheet, FormFooter, numeric/text inputs, ChoiceChips).

## Skills used
design:design-critique · design:accessibility-review · design:ux-copy
