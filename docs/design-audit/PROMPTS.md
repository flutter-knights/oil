# PROMPTS — oil design audit

How this run was set up, so it can be resumed or re-run. The reusable template this came from lives
in the Wakil run (`~/Documents/work/wakil/mobile/docs/design-audit/PROMPTS.md`); below is the
oil-filled version plus what actually ran.

## What actually ran

- **Branch / location:** sibling worktree `../oil-design-audit`, branch `design-audit`, output in
  `docs/design-audit/`. **No `lib/` change** — design-only.
- **Tooling reused from Wakil**, re-pathed and re-tokened for oil: `_tools/` (render.mjs, sheet.py,
  gallery.py, progress.py, feature-design.js, chain.js, final.js), `_shared/` (template.html, brief.md,
  icons.md). Renderer = `playwright-core` + system Chrome (no browser download). See `tooling.md`.
- **Tokens** extracted from `lib/app/theme/*` → `tokens.md` + `_shared/template.html`. Cairo + Lucide,
  **light only**, ج.م, Latin digits, Egyptian register.
- **Before baseline = Figma + code.** 10 frames pulled from Figma section `2067:2` ("option 6 · الأبسط").
  Maestro/emulator not used as baseline — the installed app runs the out-of-scope test branch (#26–29);
  see `maestro/README.md`.
- **Inventory:** 20 design units across 7 features → `_inventory.json` + `screens.md`.
- **Pipeline:** `feature-design.js` per group (audit → 3 families → 3 variants/screen with render loop →
  2 judges → decision → consistency), anchor group **products** first; others carry a `priorNote` to it.
  Then `final.js` merges `components.md` + `_global-summary.md`. 8 cores → one chain at a time.

## Reusable prompt (oil, filled in)

```markdown
# Full visual redesign pass for every screen in oil → HTML mockups

## Context
- oil (محل الجنزوري للزيوت): Flutter app for a single Egyptian oil/lubricant shop. RTL, Arabic-first,
  Egyptian register, Android only, light theme only, local SQLite (no backend, no accounts/roles).
- Brand FIXED. Tokens = the codebase theme (lib/app/theme/*) — extracted to tokens.md, 1:1 in the
  HTML template. Primary #1F6FEB, Cairo, Lucide icons, ج.م, Latin digits.
- Before baseline = Figma (node 2067:2) + code. The running emulator is the test branch — don't use it.
- Do NOT modify lib/. Everything in docs/design-audit/ on the design-audit branch.

## Phases
0. Tooling (reuse Wakil _tools/_shared, re-path + re-token; playwright-core + system Chrome) → tooling.md.
1. Inventory from the router + features/ → screens.md + _inventory.json (20 units).
2. Before = Figma frames + code (Maestro optional; emulator here runs an out-of-scope branch).
3. Audit each unit (design:design-critique, accessibility-review, ux-copy; oil .claude/rules).
4. 3 variant families per group, 3 variants per screen (HTML on _shared/template.html), realistic
   Egyptian oil-shop data, Flutter/M3-implementable, light only.
5. Render each with Playwright (render.mjs), read the sheet, critique, fix. Max 3 iters.
6. 2 judges (UX, Flutter) → decision.md per screen; consistency pass per group.
Final: index.html gallery, components.md, _global-summary.md, progress.md.

## Rules
- Autonomy: never ask; light-only; Egyptian Arabic matching the app's voice.
- Hard variant rules in _shared/brief.md (tokens-only colours, rem text/px else, ≥48px, RTL+bidi,
  no invented features, no web-only effects, Write in chunks, Image budget ≤14).
```
