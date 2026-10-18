# Decision — settings/shop-sheet (بيانات المحل)

The three variants ship a **byte-identical sheet** (`AppBottomSheet` + 3× `CustomTextInput` +
`FormFooter` default «حفظ»); they differ only in the dimmed host board behind the scrim, which
belongs to the settings/settings and backup/export judges, not here. With the host out of scope,
the score turns on which mock most faithfully predicts the real widget render and on UX fit.

## Rubric

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| a | 4 | 3 | 3 | 3 | 4 | 5 | 5 | **27** |
| b | 4 | 4 | 4 | 4 | 4 | 5 | 5 | **30** |
| c | 3 | 3 | 4 | 2 | 3 | 5 | 5 | **25** |

UX judge: hierarchy/brand/rtl/a11y/density. Flutter judge: flutter_cost/perf.

Note on rtl: the UX judge's a=3/b=4 assumed a left-aligned phone is correct; source
(`custom_text_input.dart:89-94`) gives `TextAlign.right` for the forced-LTR phone, so the scores
should swap (a→28, b→29). B still leads on brand and a11y, so the winner holds either way.

**Winner:** variant-b

## Justification

B is the conservative «نفس الشكل، مظبوط» family: the shipped sheet, unchanged shape, with every
audit fix landed inside existing kit params (subtitle, phone hint, 3-line address, keyboard chain).
It tops the table (30/35) and matches the group house style — products chose the conservative B
family for both its form and its stop-sheet, so re-hosting on B is coherent. The two judges split
on their headline pick (UX→B, Flutter→A), but that split is entirely about mock fidelity on two
details, and since the sheet ships identically no matter which wins, the total governs and B wins.

**Graft from runner-up A (two code-faithful details B/C drew wrong — verified against source):**
1. **Phone aligns RIGHT, not left.** `custom_text_input.dart:89-94` sets `textAlign` by switching on
   `Directionality.of(context)` (app-wide **RTL**) whenever `textDirection` is non-null — the phone
   passes `TextDirection.ltr`, so the result is `TextAlign.right`. The number sits at the field's
   right (start) edge and reads LTR internally, as **A** shows. Do NOT adopt B's left alignment
   (builder-b documented a misread here).
2. **Error treatment:** `light_theme.dart:128` `errorBorder = lightColorScheme.error` = **red600** at
   1px rest / 1.5px focused (`focusedErrorBorder`); `errorStyle` text = **red700** (`AppTone.danger`).
   A ships this; B/C drew a red700 1.5px resting border — wrong colour and wrong rest width.

Also add the three undrawn states before build (all variants drew only populated + validation):
`isBusy` disabled/spinner footer; parent success snackbar «اتحفظت بيانات المحل»; root-overlay
failure snackbar «حصلت مشكلة، حاول تاني».

## Flutter mapping (winner)

Sheet tree (what ships — identical across a/b/c):

```
showAppBottomSheet(context, useRootNavigator: true, isScrollControlled: true, useSafeArea: true)
└ BlocProvider<ShopCubit> → BlocListener/BlocBuilder
  └ AppBottomSheet(
      title: l10n.settingsShop,                 // «بيانات المحل»
      subtitle: <new ARB> «الاسم والتليفون والعنوان بيظهروا في الفاتورة»,  // audit P1 #1/#2, copy-only
      footer: FormFooter(decorated: false, primaryLabel: l10n.save, onPrimary: cubit.submit,
                         isLoading: state.isBusy),
      child: Column(crossAxisAlignment: .stretch, spacing: AppSpacing.s12, children: [
        CustomTextInput(label: l10n.shopName, controller: _name, isRequired: true,
                        errorText: state.error?.localized(l10n), textInputAction: .next),
        CustomTextInput(label: l10n.shopPhone, controller: _phone, isOptional: true,
                        keyboardType: phone, textDirection: TextDirection.ltr,
                        inputFormatters: [DigitsInputFormatter.asciiDigits],
                        hint: '010 1234 5678', textInputAction: .next),   // RENDERS RIGHT-ALIGNED
        CustomTextInput(label: l10n.shopAddress, controller: _address, isOptional: true,
                        minLines: 1, maxLines: 3, textInputAction: .done,
                        onSubmitted: (_) => cubit.submit),
      ]))
```

Kit to reuse (paths under `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets`):

- `app_bottom_sheet.dart` — `AppBottomSheet` (title, **subtitle** already supported), `showAppBottomSheet`, drag handle
- `custom_text_input.dart` ×3 → `field_label.dart` (label, required `*`, «اختياري») → `custom_badge.dart` (`AppTone.neutral` soft pill: grey050 fill, grey950 ink, no border)
- `form_footer.dart` → `custom_elevated_button.dart` (`ButtonSize.xl`, full-width)
- plus `lib/core/utils/digits_input_formatter.dart` (`asciiDigits`); theme tokens from `lib/app/theme/`

New components: **none**. `--p-*` proposals: **none**. Every audit fix is an existing parameter.

## Estimated effort: S

Already-shipped `shop_sheet.dart` plus param additions (subtitle, phone hint, minLines/maxLines,
textInputAction chain) and one new ARB string for the subtitle. No kit change; audit found no P0.
