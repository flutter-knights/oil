# sales/expense-sheet — decision

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| a | 4 | 5 | 4 | 2 | 5 | 4 | 5 | 29 |
| b | 5 | 4 | 4 | 5 | 4 | 4 | 5 | 31 |
| c | 4 | 4 | 3 | 4 | 4 | 3 | 5 | 27 |

(hierarchy/brand/rtl/a11y/density = UX judge; flutter_cost/perf = Flutter judge.)

**Winner:** variant-b

## Justification

B (31) is the only variant that actually resolves the audit's top finding P1-1: today's
delete is an equal-weight 50/50 ghost that fires an irreversible `cubit.delete` with no
confirm and no undo. B de-weights it to a danger **text** secondary (Save keeps the wider
share) that opens a **drawn** two-step destructive-confirm reusing the products stop-sheet
shape (`AppBottomSheet` + `FormFooter`, danger-toned because delete is genuinely
irreversible — the anchor reserves `warning` for reversible stops, `danger` for destructive).
A still deletes on a single tap (data-loss risk for a shop's books) and revives the fused
action+confirm the products anchor explicitly rejected; C only *describes* its confirm, never
draws it, ships a future-tense edit subtitle, and reverses the real `FormFooter` order. B also
carries the correct `relativeDay` tense and the widest state coverage (drew the delete-confirm),
and continues family B, which won the anchor's form and stop-sheet — keeping every input/confirm
surface one coherent shape. A's higher density/brand can't win a screen whose headline defect is
destructive safety.

**Graft from a runner-up:** take A's/C's **LTR left-filling amount field** (digits left, «ج.م»
trailing suffix) over B's right-aligned mirror — that is how the real `CustomNumericInput`
renders. Also take A's **solid-when-selected `ChoiceChip`** (the real `ChipThemeData`
`selectedColor = AppTone.info.colors.solid`) over B's tint-outline selected state.

## Flutter mapping (winner)

**Effort: M.**

Edits `lib/features/sales/view/widgets/expense_sheet.dart` + `view_model/expense_cubit.dart`.
No new tables or models.

Widget tree:
```
showAppBottomSheet > BlocProvider(ExpenseCubit)
  > AppBottomSheet(title new/edit, subtitle relativeDay,
      footer: FormFooter(onPrimary: submit, primaryLabel,
        secondary = danger TEXT «حذف المصروف», intrinsic width → Save keeps wider share))
    > Column[
        CustomNumericInput(amount, autofocus new-only, LTR left-filling,
          suffix «ج.م» SemiBold ~half via suffixIcon:Text(style:), emphasized→TS.bold22, errorText),
        CustomTextInput(الوصف, hint «مثلاً: إيجار، كهرباء، نقل», helper «لو الوصف فاضي هيتسجل «مصروف»»),
        ChoiceChips(«اتكتب قبل كده», selected = solid blue per ChipThemeData),
      ]
  // delete → second showAppBottomSheet > AppBottomSheet(danger, «حذف المصروف؟»,
  //   consequence copy, FormFooter(primaryTone: AppTone.danger «حذف المصروف», ghost «إلغاء»))
  //   wired into ExpenseCubit.delete (replaces the instant delete + action-less toast)
```

Kit widgets to reuse (paths under `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets`):
- `app_bottom_sheet.dart` — `showAppBottomSheet`, `SheetDragHandle` + `SheetHeader`, 14px radius.
- `form_footer.dart` — footer; reuse the products group's `primaryTone` for the confirm.
- `custom_numeric_input.dart` — amount (`isRequired`, `allowDecimal:false`, `emphasized`, suffix, `errorText`).
- `custom_text_input.dart` — الوصف (`hint` + `helper` params already exist — pure params).
- `choice_chips.dart` — «اتكتب قبل كده» (selected style is theme-driven, solid blue).
- `custom_elevated_button.dart` — confirm-sheet buttons.
- `custom_snackbar.dart` — failed toast (`rootOverlay`).

New components / kit changes:
- **`FormFooter` danger secondary** — today the secondary is a hardcoded `ButtonVariant.ghost`
  in an `Expanded` (always 50/50), and `tone` never recolours ghost (widgets.md:25). Add a
  `secondaryVariant`/`secondaryTone` (danger text) + an intrinsic-width secondary path so Save
  keeps the wider share. Additive to the `primaryTone` the products group already landed.
- **`AppIcons.trash-2`** (`e18e`) for the delete glyph.
- `autofocus` param on `CustomTextInput`/`CustomNumericInput` (none exists today — P1-2).

No `--p-*` proposals (all colours come from code tokens).

**ARB (owner):** split `expenseSheetDay` into `expenseSheetDayNew` «هيتسجل على {day}» /
`expenseSheetDayEdit` «متسجل على {day}» (today's «بيتسجل» is future-tense even when editing);
add `amountWholeHelper` «بالجنيه الصحيح», the الوصف in-field hint «مثلاً: إيجار، كهرباء، نقل»,
`deleteExpense` «حذف المصروف», `expenseDeleteNote` «هيتشال من يومية النهارده، ومش هينفع ترجعه».
Keep «آجل»/«تحصيل»/«مصروفات»/«المبلغ»/«الوصف»/«اتكتب قبل كده» untouched.
