# sales/invoice — iterations

## Variant A


Scope: screen CHROME only. The A5 PDF layout (`buildInvoicePdf`) is fixed code — the preview just
renders a plausible document; I redesign app bar, preview framing, footer, loading. Family A =
minimal dense chrome, Print primary (A5 kept, thermal deferred), labelled loading + reserved footer,
muted cost/profit caption, framed A5 with gutter. States: populated, loading.

## Plan (frontend-design: plan → review-against-brief)

Brand fixed, light-only, Cairo, Lucide, blue600/700. No palette/type freedom — the "distinctive"
axis here is **document framing + layout stability**, not colour.

- **Color:** page grey050; paper white card; frame = 1px outline-variant (grey200); caption ink =
  onSurfaceVariant (grey500, AA on grey050); Print primary blue600 fill, Share outline (ghost).
- **Type:** Cairo throughout. App-bar title `TS.bold15`-ish (1rem bold), subtitle regular12 muted.
  Caption regular12 muted. Paper internals mirror the PDF scale (shop 20pt bold → ~1.25rem, etc.).
- **Layout:** AppScaffold → scroll holds [framed A5 paper] + [muted caption] with s16 gutter;
  sticky FormFooter [طباعة primary · مشاركة ghost]. Loading = same gutter frame as an outlined A5
  placeholder with centred spinner + «بنجهّز الفاتورة…», footer reserved (disabled buttons) so
  nothing jumps on load.

```
┌──────────────────────────────┐
│ فاتورة 1042            [ > ]  │  app bar: title + معاينة قبل الطباعة, back chevron RIGHT (RTL)
│ معاينة قبل الطباعة            │
├──────────────────────────────┤
│  ┌────────────────────────┐  │  s16 gutter
│  │  محل الجنزوري للزيوت    │  │  framed A5 paper (white card, 1px outline-variant)
│  │  010… · العنوان         │  │
│  │  ───────────────────    │  │
│  │  رقم / تاريخ            │  │
│  │  العميل / اللوحة        │  │
│  │  band table head         │  │
│  │  line · line · line     │  │
│  │  الإجمالي   1,940 ج.م    │  │
│  └────────────────────────┘  │
│  التكلفة والربح مش بيظهروا    │  muted reassurance caption
│         على الفاتورة          │
├──────────────────────────────┤
│  [  🖶 طباعة  ] [ 🔗 مشاركة ] │  FormFooter: Print primary, Share ghost
└──────────────────────────────┘
```

### Review against brief (revise generic bits)
- No generic-tells risk: no eyebrow caps, no 01/02, no gradient, no middle-dot decoration. The PDF's
  own `phone · address` dot is content from fixed code, not chrome decoration — kept as-is.
- Boldness spent on ONE thing: the framed-document reading + load stability. Everything else quiet kit.
- Audit fixes folded in: P1-1 caption, P1-2 labelled loading + reserved footer, P2-3 plain subtitle,
  P2-6 framed A5 gutter + outlineVariant edge. (P2-4 Print-vs-Share: family A keeps Print primary —
  A5 kept; P2-5 preview-error line noted but error isn't a required state here.)

## New ARB keys to note for the decision
- `invoicePreview` → «معاينة قبل الطباعة» (replaces «معاينة PDF · A5»)
- `invoiceCostHidden` (new) → «التكلفة والربح مش بيظهروا على الفاتورة»
- `invoicePreparing` (new) → «بنجهّز الفاتورة…»
- `invoicePreviewError` (new, for the error state) → «مقدرناش نجهّز الفاتورة، حاول تاني»

## Implementability notes (verified against code before building)
- Caption lives OUTSIDE `PdfPreview` (it's its own scroll): layout is `Column[Expanded(PdfPreview),
  caption, FormFooter]`. HTML mirrors: `.scroll` = paper only; caption pinned above footer.
- Framing maps to real `PdfPreview` params: `previewPageMargin` = s16 gutter,
  `pdfPreviewPageDecoration` = white page + 1px outline-variant edge (replaces the default shadow),
  `loadingWidget` = the labelled «بنجهّز الفاتورة…» placeholder — so it covers PdfPreview's own
  rasterising (phase b), not just `InvoiceLoading` (phase a).
- Reserved footer: `FormFooter` renders both buttons disabled until the `_pdf` future resolves
  (FutureBuilder on `_pdf`), closing both halves of P1-2. FormFooter already accepts null
  `onPrimary`/`onSecondary` → disabled; no kit change.
- Footer order: FormFooter puts primary first (Expanded), secondary second → in RTL طباعة sits on
  the **right**, مشاركة on the left. Figma mock has them swapped; I match the code (not the mock).
- Back glyph: `AppIcons.back` = e06e but Flutter mirrors it via matchTextDirection; HTML doesn't
  mirror, so the right-pointing back chevron is `&#xe06f;`, at inline-start (right).
- Paper = `aspect-ratio:148/210`, rem text → grows at 1.3× instead of clipping. 1.3× truly tests
  only the chrome (app bar, caption, footer); the real preview is a raster, device scale never
  grows it. Paper contents follow `buildInvoicePdf` (no «طريقة الدفع» row; cash sale = only
  الإجمالي; «شكرًا…» is the MultiPage footer → bottom of the A5 page).

## Iterations
- **iter 1** — rendered populated + loading + 1.3×. Clean exit, no PROBLEMS. Sheet reads well:
  plain subtitle, framed A5 on gutter, muted caption above footer, Print-primary(right)/Share-ghost
  footer; loading shows the dashed A5 placeholder + «بنجهّز الفاتورة…» with the footer reserved
  (disabled) — no jump between states. 1.3× grows only the chrome; caption stays one line, footer
  fits, paper grows (aspect-ratio) instead of clipping. All invoice P1/P2 resolved. No second pass
  needed.

- **iter 2** — hardening pass: `.paper` → `var(--c-card)` + no shadow (was `#fff` + rgba shadow,
  brief rule 3); body now `class="scroll preview"` so `--full` + the renderer's overflow checks see
  it; `.paper role="img"` with the kept `Semantics` label (title · isolated customer · money); paper
  currency sized to the amount (matches `buildInvoicePdf`'s `piece()` — removes the 8px item);
  line rows rebuilt from `invoice_text.dart` — size piece whole→«N لتر» / liter→«سايب» in the name
  column, quantity whole>1L→`saleLineJerrycans` «2 جركن», liter→`shortageLitres` «3 لتر». Re-rendered
  clean, no raw colours in screen CSS. Final.

## Deliberate exception
- Paper internal text runs below the 11px floor (contact 9px, currency 8px) **on purpose**: the paper
  is a preview of the fixed A5 PDF — in the real app a rasterised image, not interface text — drawn at
  the PDF's own `buildInvoicePdf` scale (shop 20pt, labels 9pt). Enlarging it would misrepresent A5
  density. The legibility floor is met by all actual chrome (app bar, caption, loading label, footer
  buttons ≥ 0.75rem).

## Figma vs code mismatch to flag for the decision
- Figma 08 places طباعة (filled) on the LEFT; the shipping `FormFooter` puts the primary first →
  طباعة on the RIGHT in RTL. This variant matches the code. If طباعة-on-left is wanted, it's a
  FormFooter order change (kit), not a per-screen tweak.

## Variant B


## Plan → review-against-brief (frontend-design, before coding)

**Subject.** The invoice SCREEN (08): a preview of the fixed A5 PDF with print/share in the app bar
footer. Scope = chrome only. The A5 paper's internal layout is fixed code (`buildInvoicePdf`) — I draw
it as a faithful reference but redesign only the chrome around it: app bar, preview framing, caption,
footer, loading.

**Family B thesis.** Keep the chrome order exactly (Print primary filled, Share ghost outline). Every
change additive. Spend the whole budget closing the audit P1/P2s with existing kit — no rethink.

**Tokens / type / layout** (brand fixed, so no palette or font choice — the "distinctive" axis here is
*restraint and correctness*, not invention):
- Colour: `--c-surface` grey page, `--c-card` white paper, `--c-outline-variant` frame + divider,
  `--c-primary` print fill, `--c-primary-ink` ghost label, `--c-on-surface-variant` muted caption.
  (The invoice chrome has no payment badge — the A5 paper itself prints المدفوع + الباقي آجل for a
  debt sale, confirmed `invoice_pdf.dart:121-123`; Figma's «طريقة الدفع / آجل» badge is a mock artifact
  the fixed PDF does not draw, so the paper reference omits it.)
- Type: Cairo only. Title `TS.bold18`-ish, subtitle `TS.regular12` muted, caption `TS.regular12` muted,
  footer labels SemiBold. Money frame on the paper total (amount bold + «ج.م» half-size SemiBold).
- Layout: AppScaffold [back-chevron-right · title+subtitle]. Scroll body = framed A5 paper with
  `s16` gutter + 1px outlineVariant edge on the grey page, then the muted cost/profit caption under the
  paper. Fixed FormFooter [طباعة primary] [مشاركة ghost].

```
┌─────────────────────────────┐
│ ‹  فاتورة 1042              │  app bar: title + «معاينة قبل الطباعة»
│    معاينة قبل الطباعة        │
├─────────────────────────────┤
│  ┌───── A5 paper ───────┐   │  s16 gutter, 1px outlineVariant frame
│  │  محل الشيخ للزيوت      │   │  (paper internals = fixed PDF, drawn faithfully)
│  │  … invoice table …    │   │
│  │  الإجمالي  500 ج.م     │   │
│  └───────────────────────┘   │
│  التكلفة والربح مش بيظهروا…   │  muted caption (new ARB) — P1-1
├─────────────────────────────┤
│ [ 🖨 طباعة ]  [ ⇪ مشاركة ]   │  FormFooter: print primary, share ghost
└─────────────────────────────┘
```

**Review-against-brief (generic-default check).** This surface gives almost no free axis — brand, font,
light-only all fixed, and the task pins the chrome order. The risk is not a "generated tell" but
*under-delivering the fixes*. Checked each generic trap: no ALL-CAPS eyebrow, no 01/02 numbering, no
middle-dot meta chain (I am *removing* the «PDF · A5» dot-chain the audit flagged), no gradient, one
shadow level. The one place to "spend boldness" per frontend-design is restraint: the paper reads as a
real document on the grey page via the frame + gutter, and nothing competes with it. Plan stands.

**P0/P1/P2 closed by this variant:**
- P1-1 cost/profit caption «التكلفة والربح مش بيظهروا على الفاتورة» — muted line under paper. New ARB.
- P1-2 labelled loading «بنجهّز الفاتورة…» + reserved footer height (ghosted, non-interactive) so no jump.
- P2-3 subtitle → «معاينة قبل الطباعة» (drop «PDF · A5» jargon + dot-chain).
- P2-6 framed A5: `s16` gutter + outlineVariant edge.
- P2-4 chrome order kept (Print primary, Share ghost) — explicit family-B decision, audit calls it a judgment call.
- (P2-5 preview-specific error line is noted for the owner; error is not a required state here.)

**States:** populated, loading (required keys).

## New / changed ARB (for the decision stage — flag, don't touch app code)
- `invoiceCostHidden` «التكلفة والربح مش بيظهروا على الفاتورة» — new (P1-1).
- `invoicePreparing` «بنجهّز الفاتورة…» — new, loading label (P1-2).
- `invoicePreview` → change value to «معاينة قبل الطباعة» (was «معاينة PDF · A5») (P2-3).
- `invoicePreviewError` «مقدرناش نجهّز الفاتورة، حاول تاني» — new, preview-specific (P2-5), noted
  for the owner; error is not a required state on this surface, so not drawn.

## Flutter mapping notes (for implementation-cost score)
- Caption lives as a sibling under `PdfPreview`, not inside it: `Column[Expanded(PdfPreview), caption,
  FormFooter]` — `PdfPreview` has no below-pages slot.
- Framed paper: set `PdfPreview.previewPageMargin` (s16) + `pdfPreviewPageDecoration`
  (outlineVariant border) — a two-parameter change, cheap. Verify both exist in printing 5.15.1.
- Loading: gate the footer with a `FutureBuilder` on `_pdf` so print/share are **disabled** (not absent)
  during both the cubit load and `PdfPreview` rasterising; feed `PdfPreview.loadingWidget` the same
  labelled spinner so the two phases match. Verify `loadingWidget` exists in printing 5.15.1.
- Footer order confirmed from `form_footer.dart`: `Row[Expanded(primary), Expanded(ghost)]` → primary
  (طباعة) lands at the start = **right** in RTL, ghost (مشاركة) left. Matches Figma; no param needed.
- **Paper = rasterised fixed PDF, not Flutter text** → sized in px, exempt from the 12px min and the
  1.3× text-scale (confirmed: 1.3× grew only the chrome, paper unchanged, no overflow).

## Iterations
- **iter 1.** Built chrome (app bar, framed A5, caption, footer) + the two states; drew the paper
  faithfully from `buildInvoicePdf` (debt sale: الإجمالي/المدفوع/الباقي آجل, جركن/عبوات/سايب). Render
  clean (no PROBLEMS), 1.3× no overflow. Within-iter fix: the three total amounts used `dir="ltr"`
  which flipped the money frame (amount-left/«ج.م»-right); switched to `<bdi>amount</bdi> ج.م` in RTL
  so amount sits right and «ج.م» left, matching the PDF and Figma «ج.م 500». Done at iter 1 — a
  conservative chrome pass with no open layout defects.
- **iter 2 (continuation of a cut-off run).** Re-rendered populated + loading + 1.3×, re-read the
  sheet against the audit. All P1/P2 fixes verified on-screen: caption muted under the framed paper,
  loading labelled with the footer reserved (buttons ghosted/disabled, no jump), subtitle plain,
  s16 gutter + outlineVariant frame reads as a document on the grey page. 1.3× grows only the chrome;
  the rasterised A5 is unchanged, no overflow. Footer order kept = real `FormFooter`
  `Row[Expanded(primary), Expanded(ghost)]`, so طباعة sits at the start (right in RTL), مشاركة left —
  this is the shipping widget's order; Figma's mock draws them mirrored, code is the authority. No
  further changes needed.
- **Verification (this session).** Read the real code: `form_footer.dart` build is
  `Row[Expanded(primary), Expanded(ghost)]` → primary (طباعة) at start = **right** in RTL, confirming the
  render. ARB `invoicePrint`=«طباعة», `invoiceShare`=«مشاركة», `invoiceTitle`=«فاتورة {number}» all match
  on screen; `invoicePreview` is still «معاينة PDF · A5» in ARB, so «معاينة قبل الطباعة» is a *proposed*
  value change (P2-3), not a drop-in. `invoice_pdf.dart:121-123` prints المدفوع + الباقي آجل for a debt
  sale, so the drawn paper is faithful. `PdfPreview` in printing 5.15.1 exposes `previewPageMargin`,
  `pdfPreviewPageDecoration` and `loadingWidget` — the framed-paper + labelled-loading mapping is a
  cheap real-param change, confirmed in pub-cache.

## Skills used (this session)
- **frontend-design:frontend-design** — ran the plan → review-against-brief step (above) before
  finalizing; this surface's only free axis is restraint/correctness, so the design spend is the framed
  document on the grey page and nothing competing with it. No generic tells (no ALL-CAPS eyebrow, no
  01/02 numbering, removed the «PDF · A5» dot-chain, one shadow level).
- **design:ux-copy** — checked the three new/changed strings in the app's Egyptian register against the
  existing ARB voice («النهارده»، «خالصة»، «قرب يخلص»): «بنجهّز الفاتورة…» (present-continuous, warm,
  matches «بنجهّز» register), «التكلفة والربح مش بيظهروا على الفاتورة» (plain colloquial reassurance,
  keeps «التكلفة»/«الربح»), «معاينة قبل الطباعة» (drops the PDF/A5 jargon a shopkeeper won't parse).
  All keep the exact ARB terms, no synonym drift.

## Variant C


Scope: **screen chrome only** — app bar, framed A5 preview, reassurance caption, print/share footer,
loading. The PDF page layout (`buildInvoicePdf`) is FIXED CODE; I only draw a faithful static paper
inside the frame so the preview reads true. States: `populated`, `loading` (task-pinned).

## Plan (frontend-design: plan → review-against-brief)

Brand + type + colour are fixed (Cairo, blue600, light-only, tokens). So the "design" here is IA +
interaction, per the brief. Nothing to invent on palette/type.

**Family-C distinct treatment for this surface:** `ShareFirstInvoice` — Share is the **primary**
(filled blue) act, Print **secondary** (outlined), because there's no counter printer and thermal is
deferred, so sending the PDF on WhatsApp/wherever is the commoner act. (No WhatsApp *action* added —
that's #29, out of scope; Share stays the generic share.) Everything else = shared baseline kit.

**Baseline fixes folded in (all six families share these):**
- P1-1 reassurance caption «التكلفة والربح مش بيظهروا على الفاتورة» — muted `TS.regular12`,
  onSurfaceVariant, between the paper and the footer (new ARB key `invoiceCostHidden`).
- P1-2 labelled loading «بنجهّز الفاتورة…» + **reserved footer height** (footer drawn disabled, so no jump).
- P2-3 subtitle → «معاينة قبل الطباعة» (drops PDF/A5 jargon + the Latin runs + the dot).
- P2-6 framed A5: `s16` page gutter + `outlineVariant` edge so the paper reads as a document on grey.
- P2-5 preview-specific error line noted for handoff: «مقدرناش نجهّز الفاتورة، حاول تاني» (error not a
  pinned state here, so copy is logged, not rendered).

**Layout (ASCII):**
```
┌───────────────────────────────┐
│ فاتورة 1042            [ › ]   │  app bar: titles right, back (chevron-right) rightmost
│ معاينة قبل الطباعة            │
├───────────────────────────────┤
│  ░░ grey page, 16px gutter ░░  │
│  ┌─────────────────────────┐  │  white A5 paper, 1px outline-variant frame
│  │  محل الجنزوري للزيوت      │  │  (faithful static render of the fixed PDF)
│  │  …invoice body…          │  │
│  │  الإجمالي     500 ج.م     │  │
│  └─────────────────────────┘  │
│  التكلفة والربح مش بيظهروا…    │  muted caption, centered
├───────────────────────────────┤
│  [  مشاركة  ]  [  طباعة  ]     │  FormFooter: Share primary filled, Print secondary outlined
└───────────────────────────────┘
```
Alignment: RTL, titles right-aligned, caption centered, footer two equal columns.

**Review against brief (anti-generic check):** No hero/eyebrow/numbered markers — this is an operate-mode
document preview, boldness is NOT spent here (the family spends it on the sales *tape*). The one
opinionated call is flipping Share to primary; the rest is disciplined kit. No cards-kit overuse (one
paper, one footer). No gradient/shadow tricks. Passes.

## Handoff notes (decision stage)

- **Footer slot order.** `form_footer.dart` builds `Row(children:[Expanded(primary), Expanded(ghost secondary)])`.
  Primary is the **first** child → renders on the **RIGHT** under RTL; secondary on the LEFT. So variant C draws
  Share (primary, filled) **right**, Print (secondary, ghost) **left**. Figma 08 mocks it mirrored (filled
  Print on the left) — one of several figma inaccuracies the audit already flags (wrong shop name «الشيخ»,
  pink آجل badge, stray «#»); the widget code is authoritative.
- **Paper is PDF-faithful, px-sized.** The paper redraws `buildInvoicePdf` output exactly: centered shop name
  (seeded «محل الجنزوري للزيوت», not figma's «الشيخ»), phone+address only when present, فاتورة رقم/التاريخ pair,
  العميل/رقم اللوحة pair, grey table band (الصنف/الكمية/السعر/الإجمالي), hairline-split line rows («سايب» for a
  loose litre line), then الإجمالي (bold) + المدفوع (green700) + الباقي آجل (red700) for a آجل sale, and
  «شكرًا لتعاملكم معنا». **No «طريقة الدفع» badge** — the PDF has none (figma's pink pill is not in code). Table
  amounts are bare numbers; «ج.م» only on the totals block, same weight/size as the number (PDF convention, not
  the app MoneyText half-size frame). The paper's text is sized in **px** — the one deliberate exception to the
  rem rule — because `PdfPreview` rasterises the A5 page to a bitmap that ignores `TextScaler`; at 1.3× the chrome
  grows and the paper correctly does not.
- **Loading = one phase.** Pass the labelled spinner («بنجهّز الفاتورة…») as `PdfPreview`'s `loadingWidget`, and
  enable the footer only when the bytes future completes (not on `InvoiceLoaded`), merging the audit's two loading
  phases. A disabled FormFooter needs nullable `onPrimary`/`onSecondary` or an `enabled`/`isLoading` gate —
  `isLoading` already disables secondary + shows a primary spinner; for a greyed-but-labelled reserved footer add
  an `enabled` flag (small kit change). Frame drawn with `pdfPreviewPageDecoration` (white fill, outlineVariant
  border, default shadow removed).
- **New ARB keys:** `invoiceCostHidden` = «التكلفة والربح مش بيظهروا على الفاتورة»; `invoicePreview` reworded to
  «معاينة قبل الطباعة»; `invoicePreviewError` = «مقدرناش نجهّز الفاتورة، حاول تاني» (preview-specific, replaces the
  generic `genericError` on the PdfPreview `onError`/InvoiceError paths); loading label `invoicePreparing` =
  «بنجهّز الفاتورة…».

## Iterations
- **iter 1** — Built both states + 1.3× test. Render clean (exit 0, no overflow/clip). Populated: app bar (back
  chevron-right on the right, title «فاتورة 1042», subtitle «معاينة قبل الطباعة»), framed A5 paper (16px gutter,
  outlineVariant edge) redrawing the fixed PDF, muted cost/profit caption, footer Share-primary(right)/Print-ghost(left).
  Loading: labelled spinner, caption + footer reserved (disabled, greyed) so nothing jumps when load finishes.
  At 1.3×: chrome/caption/buttons scale, paper stays fixed (px) — intended; no overflow. No P0/P1 left open for
  the chrome. Accepted (caption uses the audit-mandated onSurfaceVariant token).
- **iter 2** — Re-invoked `frontend-design:frontend-design` (plan → review-against-brief re-checked: this is an
  operate-mode document preview; boldness stays on the sales tape, the one opinionated call here is Share-primary;
  no hero/eyebrow/numbered-marker tells; one paper + one footer, no card-kit overuse) and `design:ux-copy` on the
  four new strings — all clear, concise, Egyptian register; only fix was spelling «مقدّرناش»→«مقدرناش» (drop the
  shadda, match the audit) in the handoff. Code fixes from self+advisor critique: (1) removed the `.paper`
  `box-shadow` — a raw rgba outside `:root` broke rule 3 and contradicted the "shadow removed" handoff note; the
  `outline-variant` border frames the paper alone; (2) set `.paper` `border-radius: 0` — `pdfPreviewPageDecoration`
  can't clip the square rasterised bitmap, so a rounded border would leave square corners poking past (a page reads
  square anyway); (3) `white-space: nowrap` on the Latin `<bdi>` in `.pcol-item` so «Shell Helix HX7 10W-40» wraps
  before the grade, not mid-token. Re-rendered both states + 1.3×: exit 0, no overflow/clip, grade no longer splits.
