# Decision — products/new-product

Rubric: UX judge scores hierarchy / brand / rtl / a11y / density; Flutter judge scores
flutter_cost / perf (5 = cheapest / safest).

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| a «دفتر الجرد» | 5 | 3 | 3 | 5 | 5 | 3 | 5 | **29** |
| b «نفس الشكل، مظبوط» | 4 | 5 | 3 | 5 | 4 | 5 | 5 | **31** |
| c «الرف» SteppedForm | 3 | 4 | 5 | 5 | 2 | 2 | 4 | **25** |

**Winner:** variant-b

Both judges (UX and Flutter) independently recommend B, and it tops the combined rubric. B keeps
today's two-`SectionCard` form in place and closes the entire audit backlog additively — size-aware
جركن↔عبوة copy, the «افتراضي من الإعدادات» default helper, the auto-name preview moved to a
persistent helper line, and a scale-safe 3-up numeric grid. It is the cheapest to ship and the most
consistent with the app's shared form language (`SectionCard` is used across debts, new-sale, backup
and export), which best honours this project's standing constraints: familiarity is the deliverable
and no over-engineering. A scores highest on density/hierarchy but pays a real consistency penalty —
it alone abandons `SectionCard` and goes card-less, diverging from every other form — plus a custom
responsive grid. C is out: a 3-step wizard is the wrong interaction for fast one-shot counter entry
(worst density) and needs a `NewProductCubit` change (per-step validation) plus new ARB.

**Graft from a runner-up:** take A's three labeled hairline group headers (الأساسيات / البيع والسعر /
المخزون) as `SectionHeader`s *inside* B's two cards — the only axis where A clearly beats B is
wayfinding, and named groups add it without leaving the card system.

**Shared RTL fix (applies to whichever ships):** both A and B draw the back button on the LEFT edge.
The real `AppScaffold` builds leading as the first child of the title `Row` with
`automaticallyImplyLeading: false`, so in RTL it renders on the RIGHT (C is the only variant that got
this right). Build the back button on the right.

## Flutter mapping — variant B

Widget tree:

```
AppScaffold (app_scaffold.dart)                         // back = CustomIconButton, AppIcons.back, RIGHT in RTL
└─ SingleChildScrollView > Column
   ├─ CalloutPanel (callout_panel.dart, AppTone.warning) // prepended only on a stopped-product match
   ├─ SectionCard (section_card.dart) — identity
   │  ├─ CustomTextInput (name, optional, helper = persistent auto-name line)
   │  ├─ Row[ AppAutocompleteField (brand) · CustomTextInput (grade, dir ltr) · CustomNumericInput (size, suffix لتر) ]
   │  └─ CustomSegmentedControl<SaleMode> (طريقة البيع)   // size-aware: «عبوة بس» / «جركن بس»
   └─ SectionCard — stock & price
      ├─ Row[ CustomNumericInput cost · wholePrice · literPrice ] (suffix ج.م)   // wholePrice label size-aware
      └─ Row[ CustomNumericInput sealedQty · looseLiters (suffix لتر) · minSealed (helper «افتراضي من الإعدادات») ]
bottomNavigationBar: FormFooter (form_footer.dart) — «حفظ المنتج», xl, isLoading on save
```

Reuse from `lib/core/widgets/`: `app_scaffold.dart`, `section_card.dart`, `card_container.dart`,
`form_footer.dart`, `custom_elevated_button.dart`, `custom_text_input.dart`,
`custom_numeric_input.dart`, `app_autocomplete_field.dart`, `custom_segmented_control.dart`,
`callout_panel.dart`, `field_label.dart`, `custom_icon_button.dart`, `money_text.dart` (for the ج.م
frame). Optional graft: `section_header.dart` for the three in-card group labels.

New shared components: none structural. One kit change only — add `helperMaxLines: 2` /
`errorMaxLines: 2` to `CustomTextInput` (or to `light_theme`'s `inputDecorationTheme`) so the
reserved caption slots don't ellipsis-clip «افتراضي من الإعدادات» in a ~103px column. The size-aware
label selector is view + ARB, not a widget.

`--p-*` proposals relied on: none — tokens only (`--c-*`).

New ARB keys the fix needs (not widgets): `saleModeWholeBottle` «عبوة بس», `wholePriceBottle`
«سعر العبوة», `sealedQtyBottle` «عبوات مقفولة», `saleModeBothBadgeBottle` «عبوة + لتر»,
`minSealedDefaultHelper` «افتراضي من الإعدادات». The auto-name helper reuses existing
`autoNameHint` / `autoNameEmpty` (moved from hint to a persistent helper line).

## Carried gaps (all three variants)
- Size-aware جركن↔عبوة needs a real code/ARB change: today labels + `ProductText.saleModeBadge`
  hardcode جركن at every size, while 04's list switches on `countsBottles` (sizeMl ≤ 1000).
- Unreachable audit error: `tooLarge`/`aboveRemaining` («لازم يكون أقل من الإجمالي») is a sales
  string; new-product's `_validate` emits only `required` / `invalidNumber`.
- Undrawn states shared by all three: the save-in-progress footer spinner (`FormFooter.isLoading`),
  the saleMode-liter case, and P2-5 (start() silently swallows settings/brands load failures — no
  open-error frame exists to design).

## Estimated effort: S
