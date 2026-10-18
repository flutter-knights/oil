# Audit — settings/shop-sheet (بيانات المحل)

No `before/` dir and `figma_frame: —` in the inventory: **audited from code**
(`shop_sheet.dart`, `shop_cubit.dart`, the composed kit, `light_theme.dart`, ARB, tokens.md).
Sheet = `showAppBottomSheet` over a dimmed /settings: name (required), phone (optional, LTR,
ASCII digits), address (optional), footer «حفظ». Default primary tone. Light only.

A plain, correct reuse of the kit. No P0. The gaps are context/copy and small density wins,
all inside existing widget params — no new feature, no new token.

## P1 — consistency & context

| # | Finding | Evidence | Fix |
|---|---------|----------|-----|
| 1 | Sheet has **no `subtitle`**, so it opens as a bare title + three fields. Both siblings give one — `expense_sheet.dart:101` (`expenseSheetDay`), `collection_sheet.dart:100` (`recordSubtitle`). Shop is the only data sheet with none. | `shop_sheet.dart:88` passes only `title:`; `AppBottomSheet` supports `subtitle` (`app_bottom_sheet.dart`, widgets.md:49) | Add a subtitle. It also closes finding #2. |
| 2 | **Silent data loss is unexplained.** A cleared phone/address saves as `null` (`shop_cubit.dart` submit) and the invoice header prints exactly these three fields (CLAUDE.md, invoice section) — so blanking a field removes it from every future فاتورة, with no hint. | `shop_cubit.dart` `phone.isEmpty ? null`; invoice reads stored name/phone/address | Use the subtitle (copy-only, no feature): «الاسم والتليفون والعنوان بيظهروا في الفاتورة». |

## P2 — density, speed, copy

| # | Finding | Evidence | Fix |
|---|---------|----------|-----|
| 3 | **Address is single-line** — a real address (`ورشة… شارع… بجوار…`) clips to one line. | `shop_sheet.dart` address `CustomTextInput` (default `maxLines:1`) | `minLines:1, maxLines:3`; both are existing params. |
| 4 | **No keyboard field chain.** Each field returns a bare newline/done; nothing moves name→phone→address→submit. Slow at the counter. Note: siblings share this gap, so it is app-wide, not shop-specific. | no `textInputAction`/`onSubmitted` in `shop_sheet.dart`; param exists (widgets.md:29) | name/phone `textInputAction.next`, address `.done` → `cubit.submit`. |
| 5 | **Phone offers no format cue.** The field accepts spaces/`+` (the `asciiDigits` formatter only folds ٠-٩→0-9, strips nothing — `digits_input_formatter.dart`), but an empty LTR box gives no example. | `shop_sheet.dart` phone input, no `hint` | `hint: '010 1234 5678'` (existing param), Latin digits, reads LTR. |
| 6 | **Required copy is generic.** On empty-name submit the field shows «مطلوب» (`fieldRequired`, `app_ar.arb:44`), which just repeats the `*` and the spoken label. | `field_error.dart` `FieldError.required`; `shop_cubit.dart` emits it | ux-copy: field-specific «اكتب اسم المحل» reads warmer. **Caveat:** `FieldError.required` is a shared enum every form uses — recommend keeping it shared rather than rippling a change; a per-field errorText is the only clean path and is optional. |

## Accessibility — passes (WCAG 2.1 AA)

- **Targets:** fields `minHeight:48` (`light_theme.dart:113`); «حفظ» is `ButtonSize.xl`=48, full-width (`custom_elevated_button.dart:12`). Meet 44–48dp (2.5.5). ✅
- **Contrast:** sheet bg is white (`light_theme.dart:155`), so grey500 labels ≈4.8:1 pass (1.4.3). Error text + required `*` use `AppTone.danger` ink = **red700** (`light_theme.dart:122`, theming.md:123) — follows the 700-ink rule, not red600. ✅
- **Error visibility:** the `failed` snackbar is a **root Overlay** (`custom_snackbar.dart:64`, `rootOverlay:true`), not ScaffoldMessenger — it draws **above** the modal, so it is seen (3.3.1). ✅
- **Name/role:** each field has a spoken `Semantics` label with required/optional (`custom_text_input.dart`, `field_label.dart`); header is `Semantics(header:true)` (4.1.2, 3.3.2). ✅
- **Text scaling:** body scrolls (`Flexible`+`SingleChildScrollView`) and `viewInsets` padding lifts the footer over the keyboard — survives 1.3×. ✅

## RTL

- Phone forced `TextDirection.ltr` + ASCII digits: digits read left-to-right, no bidi reorder — correct. It still aligns to the page **start** (right) by design (widgets.md:29) — intentional, keep. ✅
- All spacing via `EdgeInsetsDirectional`/`AppSpacing`; Latin digits are the `ar` default. No mirroring issues (no chevrons/back in a sheet). ✅

## What works

- Correct kit composition: `AppBottomSheet` + 3× `CustomTextInput` + `FormFooter(decorated:false)`, drag handle, default tone — matches siblings' shape.
- `isBusy` covers both `inProgress` **and** `saved`, so the footer stays disabled until the pop — no double-save.
- Validation is trim-aware (`shop_cubit.dart`); clearing the name error on edit (`error:()=>null`) feels responsive.
- Success/error flow is clean: pops `true` → parent «اتحفظت بيانات المحل» (`shopSaved`, `app_ar.arb:605`); failure → `genericError` «حصلت مشكلة، حاول تاني». Good Egyptian register.
- `viewInsets` keyboard handling and root-overlay snackbar are both right for a modal sheet.

## Skills used

design:design-critique · design:accessibility-review · design:ux-copy
