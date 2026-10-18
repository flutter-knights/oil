# sales/expense-sheet — iterations

## Variant A

# iter-a — sales/expense-sheet · variant A «يومية المبيعات» (day-book · keypad-first)

## Plan → review-against-brief (frontend-design, before coding)

**Subject:** the expense-entry bottom sheet (02b), opened from the Sales tab «مصروف» toolbar action.
Audience: one Egyptian shopkeeper at the counter. Job: log a cash expense (rent, electricity,
petrol for the van, transport) in the fewest taps. Brand/tokens/light-theme are fixed — no palette
or type freedom to spend. The only free axis is **IA + interaction**, so boldness goes to one place:
**keypad-first entry**. The sheet is drawn above an open numeric keypad whose action key is «التالي»,
which is the honest, visible form of the audit's two headline fixes (autofocus + textInputAction chain).

**Tokens (fixed, from tokens.md):** blue600 primary, blue700 ink, grey page #F5F7FA, white card,
Cairo, Lucide, money frame (amount bold + «ج.م» ~half SemiBold). No `--p-*` needed.

**Layout (ASCII):**
```
[ dimmed Sales tab — real day-book host, scrim over it ]
────────────────────────────── scrim ──────────────────────────────
┌───────────────────────── sheet (14px top radius) ─────────────────┐
│                         ──── handle ────                           │
│  مصروف جديد                                                        │
│  هيتسجل على النهارده                        (relativeDay subtitle) │
│  ┌─ المبلغ * ───────────────────────────── [ 1,  ] ج.م ┐  focused │
│  بالجنيه الصحيح                                        (helper)    │
│  ┌─ الوصف (اختياري) ── مثلاً: إيجار، كهرباء، نقل ──────────────┐   │
│  لو سِبته فاضي هيتسجل «مصروف»                           (helper)   │
│  اتكتب قبل كده:  [إيجار] [كهرباء] [بنزين العربية] [نقل]  outline   │
│  ┌──────────────── حفظ المصروف ────────────────┐  (full-width)    │
└───────────────────────────────────────────────────────────────────┘
┌──────────────── numeric keypad (OS, amount focused) ──────────────┐
│  1  2  3                                                           │
│  4  5  6                                                           │
│  7  8  9                                                           │
│  ⌫  0  التالي   ← action key = textInputAction.next (the chain)    │
└───────────────────────────────────────────────────────────────────┘
```

**Review against generic defaults:** no cream/terracotta, no all-caps eyebrow, no 01/02 numbering,
no middle-dot meta chains, no gradient pills — all forbidden by the brief and avoided. The keypad is
not decoration: it demonstrates the exact P1 fixes and fills the modal realistically. Delete is NOT
in this sheet's footer (family-A rule: delete lives in the fused row-⋮ sheet on the Sales tab), so
the footer is a single full-width «حفظ المصروف» — no 50/50 danger mis-tap risk (audit P1-1 resolved
structurally).

## Audit fixes mapped
- P1-1 destructive delete → removed from sheet entirely (fused ⋮ sheet owns it per family A).
- P1-2 autofocus + chain → amount focused (ring+caret), keypad up, action key «التالي».
- P1-3 hint → in-field «مثلاً: إيجار، كهرباء، نقل»; untitled note → field helper «لو سِبته فاضي…».
- P2-2 subtitle → `relativeDay` «هيتسجل على النهارده» (proposed ARB `expenseSheetDayRel`).
- P2-3 «ج.م» suffix → SemiBold ~0.5× onSurfaceVariant (money frame).
- P2-4 whole-pounds → helper «بالجنيه الصحيح»; validation message stays «مطلوب» not «رقم مش صحيح».

## States (corrected after advisor — this surface IS the fused edit+delete sheet, one `showExpenseSheet(day, expense)`)
The two keys cover both entry points so A shows its distinct treatment (delete lives HERE, in a
hairline group — not in the footer, not a separate sheet):
- `populated` — **edit mode** (opened from a Sales row ⋮): «تعديل المصروف», amount 320, الوصف «كهرباء»
  (matches host row 2 exactly → «كهرباء» chip shows selected). **No keypad** — autofocus is only right
  for a new expense; opening the keypad over the delete control would hide it. Delete sits in a
  hairline-separated group at the body's end: danger **tonal** button «حذف المصروف» (CustomElevatedButton
  `variant: tonal, tone: danger` — `tone` never recolours ghost, widgets.md:25) + consequence line.
  Footer = one full-width «حفظ التعديل» (also resolves P2-1's 50/50 truncation). **1.3× runs on this
  state** — no keypad, so it has room.
- `validation` — **new mode** (opened from the «مصروف» toolbar action): «مصروف جديد», amount focused +
  keypad up, amount empty → red border + «مطلوب» (errorText replaces the helper, not both); الوصف typed
  «بنزين العربية» so it reads as a forgotten amount. Carries the keypad-first idea; action key = arrow
  glyph (system UI, not app copy «التالي»).

Delete the template's empty/loading/error sections; keys are exactly `populated` + `validation`.

## Proposed ARB (document, don't build)
`expenseSheetDayRelFuture` «هيتسجّل على {relativeDay}» · `expenseSheetDayRelPast` «اتسجّل على {relativeDay}» ·
`expenseWholeHelper` «بالجنيه الصحيح» · `expenseTitleHint` «مثلاً: إيجار، كهرباء، نقل» ·
`deleteExpense` «حذف المصروف» · `expenseDeleteNote` «هيتشال من يومية النهارده، ومش هينفع ترجعه».

## Log
- **iter 1** — built both states; rendered populated/validation + 1.3× on populated. Saw: edit sheet
  (resting amount 320, selected «كهرباء» chip, danger-tonal «حذف المصروف» in a hairline group, full-width
  «حفظ التعديل») and new sheet (red-bordered empty amount + «مطلوب», blue caret, typed «بنزين العربية»,
  numeric keypad up with a blue next-arrow action key, ~130px of day-book host still visible). Render
  exited clean (no overflow/clip/Cairo problems). 1.3× on the edit state survives — chips wrap to 2 rows,
  delete group + footer fit, no truncation. Fixed: typed title «بنزين العربية» matches a chip → marked it
  selected (matches the code's `selected == title.trim()`).
- **iter 2** — fixed 3 brief/audit violations found on review: (1) raw hex in the keypad → tokens (tray
  `--c-outline-variant`, digit keys `--c-card`, fn key `--c-surface`); (2) the P1-3 in-field hint was never
  drawn because الوصف was filled in both states → in `validation` cleared الوصف so «مثلاً: إيجار، كهرباء،
  نقل» shows in-field, deselected all chips, «مطلوب» the only error; (3) reverted the helper to the exact
  ARB «لو الوصف فاضي هيتسجل «مصروف»» (I'd reworded a "What works" string). Also matched the real amount
  field: `custom_numeric_input` forces `TextDirection.ltr` with «ج.م» as the trailing suffix → number-left /
  currency-right (my first render had it flipped); added `.home-indicator{background:var(--c-card)}` to kill
  the grey seam under the sheet. Re-rendered both states + 1.3×, clean. Stopped at iter 2.
- **Not a defect, flagged for the owner:** the `expenseSheetDay` ARB is one string used for both modes;
  splitting it into future/past relativeDay forms (proposed keys above) is a tiny ARB change, not a kit one.

## Variant B

# sales/expense-sheet — variant B «نفس الشكل، مظبوط»

Family B = conservative evolution. Keep the `AppBottomSheet` + `FormFooter` shape exactly; spend
the whole budget closing the audit P1/P2 with the existing kit. Over a dimmed Sales tab (02b),
reusing the sales/sales-B host chrome.

## Plan (frontend-design: plan → review-against-brief)

Brand is fixed (brief §Product), so there is no palette/type pass — tokens come straight from
`template.html` `:root`. The design work is IA, hierarchy and interaction on one sheet.

**Token system** — inherited, not invented: Cairo 400/500/600/700; blue600 primary / blue700 ink;
grey page `#F5F7FA`; danger = red700 ink on red050 container; white card, 14px sheet radius, 10px
field, 12px button. One shadow level (none on the mock; flat borders).

**Boldness spent in one place:** the **amount field** — the sheet's single primary focus — stays the
emphasized `bold22` money frame; everything else (الوصف, chips, subtitle, footer) stays quiet kit.

**Two states** (exact keys): `populated`, `validation`.
- `populated` = **edit mode** («تعديل المصروف»): filled amount `1,500` with SemiBold ~half «ج.م»,
  الوصف = «إيجار المحل», «اتكتب قبل كده» chips with one selected, subtitle via `relativeDay`
  «هيتسجل على النهارده». Footer: primary **[حفظ التعديل]** keeps the wider share + a **danger text
  button [حذف المصروف]** (trash glyph) — not a 50/50 ghost. This is the headline P1-1 fix made visible.
- `validation` = **new mode** («مصروف جديد»): amount empty + autofocus ring + required error «مطلوب»
  attached under the field; الوصف empty showing the in-field hint «مثلاً: إيجار، كهرباء، نقل»; chips;
  footer primary **[حفظ المصروف]** full width (no delete in new mode).

Together they show both modes (new + edit) rather than two of the same, and cover every audit fix.

**Destructive-confirm (P1-1):** tapping «حذف المصروف» opens the reused products destructive-confirm
(`AppBottomSheet` + `FormFooter`, danger «حذف المصروف» / «إلغاء») — represented here by the danger
text button; the confirm is the identical kit pattern, logged not drawn (two-state budget, keeps the
mock from stacking three scrims).

**Audit fixes mapped**
- P1-1 delete: ghost 50% → **danger text button** + destructive-confirm (shown in populated). Label «حذف المصروف».
- P1-2 autofocus + chain: amount autofocused (ring in validation); chain amount→next→الوصف→done noted.
- P1-3 hint: moved **into** الوصف («مثلاً: إيجار، كهرباء، نقل»); detached loose Text removed.
- P2-2 subtitle: `relativeDay` «هيتسجل على النهارده».
- P2-3 suffix: «ج.م» SemiBold ~0.5× onSurfaceVariant.
- P2-4 validation: helper «بالجنيه الصحيح» (whole pounds); «مطلوب» on empty (not «رقم مش صحيح»).

## Review against brief (self-check for generated-design tells)
- No cream/serif/terracotta, no acid-dark, no broadsheet, no SaaS-card sprawl — one sheet, kit tokens.
- No ALL-CAPS eyebrow, no `01/02`, no middle-dot decoration (the `·` in the subtitle is dropped;
  only the day word remains), no gradient pills, no emoji. ✓
- Danger used once (delete), shortage/amber not relevant here. Amount is the single loud element. ✓
- The conservative thesis means layout == today's sheet; the value is the corrected hierarchy, not
  a rethink — which is exactly Family B's remit, not a tell.

## Autofocus rule (advisor)
Autofocus + blue caret only in **new** mode (`state.expense == null`, drawn in `validation`).
Opening the keypad in **edit** mode (`populated`) costs a dismiss for a user who came to delete, so
no focus ring there. A focused field with a required error draws Flutter's `focusedErrorBorder`
(danger border) while the cursor stays the theme cursor colour (blue) — the red border + blue caret
in `validation` is faithful, not a mix-up.

## InputDecoration behaviour honoured
`errorText` replaces `helperText`: `validation` shows only «مطلوب» under المبلغ, never «بالجنيه الصحيح»
too; the helper lives in `populated`. `hint` shows only while empty: الوصف's in-field hint
«مثلاً: إيجار، كهرباء، نقل» shows in `validation` (empty) and hides in `populated` (holds «إيجار المحل»),
where its relocated untitled helper «لو الوصف فاضي هيتسجل «مصروف»» shows instead.

## Kit gaps this screen needs (not drop-ins — flag for the owner)
- **FormFooter danger secondary.** Today the secondary is hardcoded `ButtonVariant.ghost` inside an
  `Expanded`, so it is always 50/50 and (widgets.md:25) `tone` **never** recolours ghost. The delete
  needs a `text` variant + `tone: danger` (danger ink, no fill) **and** an intrinsic-width secondary so
  «حفظ التعديل» keeps the wider share. Add `secondaryVariant` / `secondaryTone` + a non-`Expanded`
  secondary path to `FormFooter`. (Products already added `primaryTone`; this is the secondary sibling.)
- **Destructive-confirm sheet** reuses the products stop-sheet shape (`_components.md §6`,
  `AppBottomSheet` + `FormFooter`) but **danger**, not warning: primary «حذف المصروف» =
  `CustomElevatedButton(tone: danger)` filled (`--c-danger-solid`, white ≈4.8:1), secondary ghost «إلغاء».
  Opened from `cubit.delete`'s new confirm step; the current instant `cubit.delete` + action-less toast
  is replaced (audit P1-1).
- **AppIcons: add `trash-2` (`e18e`)** — the delete glyph (not in `AppIcons` today).

## Proposed ARB (log, don't reword existing terms)
- `expenseSheetDayNew` «هيتسجل على {day}» (future, new mode) and `expenseSheetDayEdit`
  «متسجل على {day}» (already-saved, edit mode) — split today's `expenseSheetDay`, whose «بيتسجل» is
  future-tense even when editing an existing expense. `{day}` = `relativeDay` («النهارده»/«امبارح»/date).
- `amountWholeHelper` «بالجنيه الصحيح» (whole-pounds helper on المبلغ, since `allowDecimal:false`).
- Keep «آجل»/«تحصيل»/«مصروفات»/«المبلغ»/«الوصف»/«اتكتب قبل كده» untouched.

## Iterations
- **i1** — rendered populated (edit) / validation (new) / delete-confirm. Saw: all fixes land —
  danger text «حذف المصروف» (not ghost 50/50), SemiBold «ج.م» suffix, `relativeDay` subtitle,
  in-field hint, «مطلوب» on empty, confirm sheet with consequence copy. Defect: the emphasized amount
  floated left (CSS `text-align:start` on an LTR element), but the kit right-aligns it
  (`textDirection:ltr` → `TextAlign.right` in RTL). 1.3× clean: chips wrap, footer buttons don't truncate.
- **i2** — `text-align:right` on `.val--amount`; «1,500» now hugs the right with «ج.م» at the field's
  inline-start, reading `1,500 ج.م`. Re-rendered populated/validation — correct, no overflow. Stopped
  (2 iters, within the 3 cap; nothing else flagged against audit or rubric).

## Variant C

# sales/expense-sheet — variant C «الشريط» (iter log)

Family C: the running tape. Expense entry lives **in** the money-flow tape as an out(−) row.
This sheet is the same corrected expense sheet, reached the C way: **tap a tape entry → edit**.
**Swipe a tape entry → delete-confirm** (Dismissible) is the C *shortcut* to the same confirm, never
the only path — a bare `Dismissible` carries no semantic action, so delete also stays in the footer
for TalkBack + discoverability (products baseline: a hidden gesture is a shortcut, never the only
path). Footer delete is a **danger text/tonal** secondary (not ghost — widgets.md:25 can't recolour a
ghost) that opens the destructive-confirm; Save keeps the wider share (kills P1-1 + P2-1).

## Plan → review-against-brief (frontend-design)

**Subject.** A one-handed counter sheet for a busy Egyptian oil-shop owner logging a cash outflow
(إيجار، كهرباء، بنزين العربية، نقل). Job: type an amount, maybe tag it, save — in two thumb taps.
Operate mode: speed + scannability, not decoration. Brand fixed (royal blue, Cairo, light-only).

**Token system** (all from code tokens — no new vars):
- Color: page `--c-surface` #F5F7FA (dimmed host), sheet `--c-card` #FFFFFF, ink `--c-on-surface`,
  muted `--c-on-surface-variant`, error `--c-danger-ink`. The sheet chrome stays neutral; **danger
  means one thing here — the validation error** (+ the footer «حذف» secondary). Header is iconless
  like its peer input sheets (audit: consistent, not a defect). Amount ink is neutral, not toned.
- Type: Cairo only. Amount is the hero: `bold28` (1.75rem) with «ج.م» SemiBold ~half (0.875rem) —
  the money frame (fixes P2-3). Labels `semi14`, helper/hint `regular12`, subtitle `regular12`.
- Layout: AppBottomSheet (drag handle + header title/subtitle), stretched column: amount field (hero),
  الوصف field with in-field hint, «اتكتب قبل كده» chips, full-width «حفظ» footer. Drawn over a dimmed
  FlowTape host (consistent with sales-C).
- Principles: boldness spent only on the **amount as money-flow hero**; the money-flow framing is
  carried by the dimmed FlowTape behind the sheet, not by toning the sheet itself. Everything quiet kit.

**Review against the brief / generic-default check:**
- No cream/terracotta, no all-caps eyebrows, no 01/02 numbering, no middle-dot decoration, no emoji —
  brand is pinned, so none of the AI tells apply. ✓
- The "amount as hero" could be a generic big-number treatment — but here it is justified: the audit
  names the emphasized amount as what already works, and family C's thesis is money-flow-first, so the
  amount leading is the brief's own direction, not a default. Kept.
- Danger tone: the validation error only; sheet chrome neutral, header iconless (peer-consistent). ✓
- Delete: a ghost can't signal danger (widgets.md:25), so footer «حذف المصروف» is a danger **text**
  secondary → destructive-confirm, with Save on the wider share. The family-C SwipeExpenseEntry on the
  tape is an added shortcut to the same confirm, not a replacement — keeps the accessible path. P1-1 ✓.

## Kit gaps to flag (not built — design-only pass)
- `FormFooter` has no `secondaryTone` (only `primaryTone` from the products group). A danger footer
  «حذف» needs it added beside §4's `primaryTone`.
- `CustomSnackBar` has no action slot → an undo-on-delete is a kit change, not a drop-in (shared with
  products-A). Confirm is used here instead.

## Audit fixes mapped
- P1-1 (delete instant/ghost/50%): footer «حذف المصروف» is a danger **text** secondary → opens a
  destructive-confirm (no instant fire); Save keeps the wider share → no equal-weight mis-tap. Tape
  swipe is an added shortcut to the same confirm.
- P1-2 (autofocus + chain): amount autofocused (shown focused, caret); chain amount→next→الوصف→
  done→submit noted on fields.
- P1-3 (hint): hint moves INTO الوصف field «مثلاً: إيجار، كهرباء، نقل»; untitled note becomes the
  field helper, verbatim ARB «لو الوصف فاضي هيتسجل «مصروف»» (`expenseUntitledHint`, no new key).
- P2-1 (1.3× footer truncation): single full-width button → survives scale.
- P2-2 (subtitle): `relativeDay` → «هيتسجل على النهارده» / «هيتسجل على امبارح».
- P2-3 (ج.م suffix): SemiBold ~half size in onSurfaceVariant (money frame).
- P2-4 (whole-pound rule): helper «بالجنيه الصحيح» under amount; «0»/empty → «مطلوب».

## New ARB needed (flag — not added this pass)
- in-field hint «مثلاً: إيجار، كهرباء، نقل» (new key, e.g. `expenseTitleHint`).
- subtitle via `relativeDay`: «هيتسجل على النهارده» / «هيتسجل على امبارح» (replaces `expenseSheetDay`).
- amount helper «بالجنيه الصحيح» (new key, e.g. `expenseWholePoundHelper`).
Reused verbatim: `expenseUntitledHint`, `amount`, `currencySymbol`, `expenseUsedBefore`, titles.

## States
- `populated` — edit mode «تعديل المصروف», reached by tapping the إيجار المحل out(−) tape entry;
  amount 1,500 focused (caret), title «إيجار المحل» + chip selected, chips from host titles, footer
  [حذف المصروف · danger text][حفظ التعديل · primary wider]. Dimmed FlowTape host behind.
- `validation` — new mode «مصروف جديد» (from «مصروف» action), amount empty after a save attempt →
  danger border + «مطلوب»; in-field hint visible, helper «بالجنيه الصحيح», no chip selected; Save
  still enabled, full-width «حفظ المصروف» (no delete in new mode). Dimmed FlowTape host behind.

## Iterations
- **iter 1 (populated, validation; 1× + 1.3×).** Saw: both states render clean (exit 0, no overflow).
  Amount hero reads as the money frame (bold 28 + «ج.م» SemiBold ~half); focused caret + blue border on
  amount; «بالجنيه الصحيح» helper; الوصف in-field hint «مثلاً: إيجار، كهرباء، نقل» (validation) / value
  (edit); untitled helper verbatim ARB; chips with selection; edit footer [حذف المصروف danger text][حفظ
  التعديل primary, wider]; new footer full-width «حفظ المصروف»; validation = red border + «مطلوب», Save
  still enabled; subtitle «هيتسجل على النهارده»; dimmed FlowTape host behind scrim; header iconless.
  At 1.3× the two-button footer holds (Save wider; «حذف المصروف» wraps to 2 lines but stays ≥48px),
  chips wrap, amount stays dominant — no truncation. Checked: no raw hex in body, no rgba/gradient/
  blur in screen CSS, one focus-ring shadow only, amounts bidi-isolated, targets ≥48px.
  (Prior planning corrections folded in before coding: delete kept in footer as danger text + confirm
  with swipe as shortcut; header left iconless; ARB quoted verbatim.)
- **iter 2 (fixes, both scales).** Three defects the renders exposed:
  (a) «حذف المصروف» wrapped to 2 lines even at 1× — the trash glyph + gap ate the ~129px share.
  Dropped the icon (a danger text secondary needs none), added `padding-inline:12px`, rebalanced flex
  1.4:1 → one line at 1× and 1.3×.
  (b) validation showed an invented «0» placeholder in `--c-outline` (3.4:1, fails AA, and reads as
  "I typed 0 and it was rejected" — the very P2-4 confusion). Removed it: empty field = caret only +
  danger border + «مطلوب».
  (c) amount field now `direction: ltr` to match the real `CustomNumericInput` (`textDirection.ltr`,
  left-aligned): digits left, caret after the last digit, «ج.م» at the end — was number-right/caret-
  before-first-digit. This is the audited "What works" field, now faithful.
  Re-rendered 1× + 1.3×: clean (exit 0), footer single-line both scales, amount hero intact. Ships.

## Render notes (for the decision stage)
- **Keyboard omitted.** The amount is autofocused, so in-app the numeric keypad would occupy the lower
  third; the render omits it. The sheet body + footer still fit above a keypad (sheet is `max-height:92%`
  and scrolls). FormFooter text-scale behaviour: both labels stay single-line at 1.3×; if a longer label
  is ever used, stack Save над delete (products' 3-up→2-up precedent).
- **Chip targets.** Chips render at 36px tall (visual) but ship with `materialTapTargetSize.padded`
  (48px tap target) — the "≥48px" claim holds for the real widgets.

## Audit coverage
P1-1 ✓ (danger text «حذف المصروف» → confirm, Save wider, no instant fire) · P1-2 ✓ (autofocus caret +
chain noted) · P1-3 ✓ (in-field hint + untitled helper) · P2-1 ✓ (1.3× footer survives) · P2-2 ✓
(relativeDay subtitle) · P2-3 ✓ (ج.م SemiBold ~half) · P2-4 ✓ («بالجنيه الصحيح» + «مطلوب»).
Kept from "What works": emphasized amount as primary focus, «اتكتب قبل كده» chips, Egyptian voice,
end-to-end kit reuse.
