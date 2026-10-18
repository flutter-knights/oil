# Design-audit brief — oil (read fully before working)

Root: `/Users/sameh/Documents/flutter_projects/oil-design-audit/docs/design-audit/` (called `$DA`).
App code: `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib`. **Never modify app code.**
This is a design-only pass. Write only inside your screen folder `$DA/<feature>/<screen>/` (plus the files a task names).

## Product + fixed brand

**oil** (محل الجنزوري للزيوت): an Arabic-first, RTL Flutter app for a single Egyptian oil/lubricant shop.
One owner (and maybe a helper) uses it all day at the counter — logging sales, chasing آجل (credit) balances,
watching stock. **Operate mode: scannability, speed and density beat decoration.** Phone only, Android only.

Brand is **fixed** — tokens in `$DA/tokens.md`:
- Primary royal blue `#1F6FEB` (blue600); ink/text blue `#1360D8` (blue700).
- Font: **Cairo** (400/500/600/700) for all text. Icons: **Lucide** only (see `$DA/_shared/icons.md`).
- **Light theme only.** The codebase has no dark palette and `theming.md` forbids inventing one — do NOT
  produce dark variants or dark tokens. One theme.
- Numerals: **Latin digits** (`12,400`, `25 سبتمبر 2026`) — `ar` already resolves to the `latn` system.
- Currency: Egyptian pound, suffix **«ج.م»** after the number, at ~half the amount's size, SemiBold (the money frame).

No new colours, no new fonts, no second theme, no new brand direction.

## Autonomy (hard)

This brief answers every question a design skill would ask: Operate mode, brand fixed, light-only, audience =
an Egyptian shopkeeper, surface = the named Flutter screen. **Never call AskUserQuestion.** Never ask the user
anything. Decide and build.

## Arabic voice

Egyptian Arabic, matching the app's existing voice — the app already says «النهارده»، «امبارح»، «خالصة»، «قرب يخلص».
Warm, plain, shopkeeper-friendly; not stiff Modern Standard, not heavy slang. **Quote the real ARB strings**
(`$DA/../../lib/l10n/arb/app_ar.arb`) and keep their exact terms — don't reword «آجل»، «تحصيل»، «مصروفات»،
«حد النقص» into synonyms. When you propose new copy, keep that register.

## Image budget (hard — agents stall and die on this)

Every image you Read enters your context; more than a handful of large PNGs makes a request stall and get killed.
- Before images: Read `before/_sheet.png` (all available before-states in one image) FIRST. Open at most **4**
  single `before/*.png` after that, only for detail the sheet can't show. If `before/` is missing or thin, say so
  and audit from the widget code + the Figma note in the inventory row.
- Renders: `render.mjs` writes `renders/<variant>--sheet.png` (every state of a run in one image). Read the sheet;
  open at most **2** single renders per iteration.
- **Total image Reads per agent ≤ 14.** Never Read a PNG to check it exists — use `ls`.

## Write in chunks (hard — a tool call over ~3 minutes is killed)

Never write a whole variant file in one call. Build it in steps, each call ≤ ~250 lines:
1. `cp $DA/_shared/template.html <feature>/<screen>/variant-x.html`, then Edit the `<style>` block (screen CSS only).
2. Edit in ONE `<section data-state>` at a time (populated first, then each other state).
3. Keep thinking short between calls; plan in `iter-x.md`, not one giant reasoning pass. Fixes are targeted Edits,
   never a full rewrite. If `variant-x.html` already exists from a cut-off attempt, continue it — don't restart.

## Inputs per screen

- Inventory row: `$DA/_inventory.json` (id = `<feature>/<screen>`): files, cubit(s), model(s), key fields, states,
  Figma frame, notes. Read the model/entity files it names for real field names and value shapes.
- Before: `$DA/<feature>/<screen>/before/` — Figma frame export(s) and any emulator capture; look at `_sheet.png`.
- Icons: `$DA/_shared/icons.md` — the ONLY glyphs that render (`<i class="i">&#x…;</i>`). Anything else is tofu.
- Template: `$DA/_shared/template.html` — copy it; carries @font-face (Cairo + Lucide, relative), the light token
  CSS variables, the 390×844 device frame + safe areas, and the state/text-scale toolbar.
- Project rules (read the ones your task touches): `$DA/../../.claude/rules/widgets.md` (the real widget kit you map
  to), `theming.md` (tokens, `TS` styles, `AppTone`, `AppSpacing`, `AppRadii`), `localization.md` (RTL, digits, bidi).

## Skills — invoke with the Skill tool (don't just recall), name them in your output

- **Audit:** `design:design-critique`, `design:accessibility-review`, `design:ux-copy`.
- **Variants:** `frontend-design:frontend-design` (mandatory — do its plan → review-against-brief step briefly in
  `iter-x.md` before coding), `design:ux-copy`.
- **Decision:** `design:design-critique`, `design:design-handoff`, `design:design-system`, `flutter-build-responsive-layout`.

## Variant HTML rules (hard)

1. One self-contained file `variant-{a,b,c}.html` from the template: `dir="rtl" lang="ar"`, 390×844 frame, safe areas.
2. States as `<section data-state="…">`: at minimum `populated`, `empty`, `loading`; add `error` where the screen can
   reach it (see inventory). Each section holds the WHOLE screen (app bar, `.scroll` body, bottom nav / FAB if the
   real screen has them). A bottom sheet or dialog is drawn over its dimmed host screen inside the device frame.
3. **Colours only via the `--c-*` (code) and `--p-*` (approved proposals in `tokens.md` › Proposed) variables.**
   No raw hex anywhere outside `:root`. No new variables except an approved `--p-*`. Cards = `--c-card` +
   `1px solid --c-outline-variant`. There is no dark theme — don't add `[data-theme=dark]`.
4. **Text sizes in `rem` only; everything else (padding, icons, radii, gaps) in `px`.** The 1.3× render grows only
   text — that is the text-scale test; the layout must survive it.
5. Touch targets ≥ 48×48px. Body text ≥ 0.75rem (12px); nothing below 0.6875rem (11px). Contrast AA (4.5:1 text,
   3:1 boundaries): on the grey page `#F5F7FA`, text uses the **700** inks (`--c-primary-ink`, `--c-danger-ink`,
   `--c-success-ink`, `--c-warning-ink`), never the 600 fills.
6. RTL: logical properties (`margin-inline-start`, `inset-inline-end`, `padding-inline`). Wrap LTR runs — phone
   numbers, Latin product names/grades like `Mobil Super 5W-30`, amounts next to `ج.م` — in `<bdi>` or `dir="ltr"`
   so they don't reorder. Chevrons mirror: in this RTL UI a "back" chevron points **right** (`chevron-right`).
7. Currency: number then «ج.م» (one convention per screen), Latin digits, thousands grouped with `,`.
8. **Realistic Egyptian oil-shop data — no lorem ipsum, no placeholder.** Products: real motor-oil lines with grade
   and size — `Mobil Super 5W-30 — 4 لتر`, `Castrol GTX 20W-50 — 1 لتر`, `Shell Helix HX7 10W-40 — 4 لتر`,
   `Total Quartz 5W-40 — 5 لتر`, gear oil, شحم (grease). Prices in ج.م (a litre bottle ~ 180–900). Customers:
   Egyptian names and workshops — `ورشة الحاج مجدي`، `كراج النور`، `أحمد سيد`، `محل البركة`. Phones Egyptian
   mobile: `010 1234 5678` / `011…` / `012…` / `015…`. Dates like `امبارح`، `15 سبتمبر`. Match the real models'
   fields (read them from the inventory row).
9. **Flutter / Material 3-implementable only.** Every element maps to a standard widget (`Scaffold`, `AppBar`,
   `NavigationBar`, `FloatingActionButton`, `Card`, `ListTile`, `TextField`, `SegmentedButton`, `FilterChip`,
   `SearchBar`, `Badge`, `LinearProgressIndicator`, `showModalBottomSheet`, `DraggableScrollableSheet`,
   `ExpansionTile`, `Dismissible`) or a simple custom widget, and **prefer oil's own kit** in `lib/core/widgets/`
   (see `widgets.md`). No `backdrop-filter`, no stacked shadows, no large blurs, no per-item list animations, no
   gradients as decoration, no CSS-only tricks (`:has` layouts, `clip-path` art). One shadow level max; prefer
   tonal surfaces (`--c-card` on the grey page).
10. Keep the app's information architecture and features (the 5 tabs, routes, sheets, the data each screen shows).
    Redesign layout, hierarchy, density and interaction — **don't invent features the app lacks** (no restock/edit
    flow, no multi-account, no dark toggle). A new affordance must use data the model already has.
11. No design-generation tells: no ALL-CAPS eyebrows, no `01 / 02` numbering on non-sequences, no middle-dot meta
    chains as decoration, no gradient pills, no emoji.

## Render + feedback loop (every variant)

```bash
cd $DA/_tools
node render.mjs ../<feature>/<screen>/variant-a.html --states populated,empty,loading[,error]   # light only (default)
node render.mjs ../<feature>/<screen>/variant-a.html --states populated --scales 1.3             # text-scale test
node render.mjs ../<feature>/<screen>/variant-a.html --states populated --full                   # long screens only
```

Renders land in `renders/` (390×844) plus a `--sheet` PNG per run. A non-zero exit prints PROBLEMS (overflow,
clipped text, missing state, Cairo not loaded) — fix them. Then **Read the sheet PNG yourself**, critique against
the audit + rubric, fix, re-render. **Max 3 iterations.** Log each in `iter-<letter>.md` (your own file — other
builders run in parallel; one bullet per iteration: what you saw → what you changed). The decision stage merges them.

## Rubric (1–5 each)

hierarchy & scannability · brand consistency · RTL correctness · accessibility · density fit for a busy shopkeeper ·
Flutter implementation cost (5 = cheapest) · perf risk (5 = safest).

## Output style

Terse. Tables and bullets, no filler. Arabic copy in the app's Egyptian register (see Arabic voice).
