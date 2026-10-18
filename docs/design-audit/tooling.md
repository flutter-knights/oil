# Phase 0 — tooling

Adapted from the proven Wakil design-audit run (`~/Documents/work/wakil/mobile/docs/design-audit`): the
`_tools/`, `_shared/` and `maestro/` scaffolding, re-pathed and re-tokened for oil. Design-only pass — no
app code is touched. Everything lives on the `design-audit` branch in the sibling worktree
`../oil-design-audit`, under `docs/design-audit/`.

## Environment

| | |
|---|---|
| Disk free | ~18 GB (brief wants ≥20; kept lean by not downloading a browser) |
| RAM | 16 GB, ~39% free (healthy — `vm_stat` "pages free" is misleading on macOS) |
| Flutter | 3.44.6 (Dart 3.12.2), the pinned version |
| Emulator | `Pixel_10_4` (one AVD) |
| Node | v24.17.0 |
| Maestro | 2.10.0 |
| Chrome | present (used by Playwright via `channel: 'chrome'` — no Chromium download) |

## Installed / built

- `playwright-core@^1.56` in `_tools/` (driven through the system Chrome, so no ~1 GB browser download).
  `node_modules/` is gitignored.
- `render.mjs` — Playwright renderer: each `variant.html` → PNG per state at 390×844, a text-scale (1.3×)
  pass, an optional `--full` long-page pass, and a contact `--sheet` per run (`sheet.py`, Pillow 11.3).
  It fails non-zero on horizontal overflow, clipped text, a missing state, or Cairo not loading.
  **Default theme is light only** (oil has no dark theme).
- `feature-design.js` / `chain.js` / `final.js` — the per-group and cross-group Workflow scripts
  (audit → 3 families → 3 variants per screen with render loop → 2 judges → decision → consistency → merge).
- `gallery.py` (`index.html`) and `progress.py` (`progress.md`) — report generators.
- `_shared/template.html` — 390×844 Android frame, Cairo + Lucide `@font-face`, oil's light tokens as
  `--c-*` CSS variables, state/text-scale toolbar. **Smoke-tested**: Arabic renders in Cairo, Lucide
  glyphs render (no tofu), RTL + money frame correct, exit 0.
- `_shared/brief.md` — the contract every subagent reads. `_shared/icons.md` — the Lucide glyph set
  (the 26 in `AppIcons` + a curated, verified extra set from `lucide_icons_flutter` 3.1.20).
- `tokens.md` — the token set extracted from `lib/app/theme/*` and `app_format.dart`, 1:1 with the template.

## Tools used for what

- **Playwright (playwright-core + system Chrome):** render the HTML mockups to PNG so they can be seen,
  critiqued and judged. The only way the loop "looks at" its own output.
- **Maestro + the Pixel AVD:** available (2.10.0, one AVD). This pass uses the **Figma frames + code** as the
  "before" baseline — the 10 designed frames render crisply and match the built app, and the later sheets with no
  frame are audited from code. A live-app Maestro capture (real empty/loading states, the no-frame sheets) is a
  clean follow-up if the owner wants photographic before-shots; it is not run here to avoid an emulator competing
  with the render-heavy design pipeline.
- **Figma MCP (file `mUmZTRKRYhOp2bUMrQWm5D`, node `2067-2`):** the design source of truth — frame
  screenshots as a second "before" reference, and `get_variable_defs` to cross-check tokens (→ `tokens.md`).
- **Design skills** (`frontend-design`, `design:design-critique`, `design:accessibility-review`,
  `design:ux-copy`, `design:design-system`, `design:design-handoff`, `flutter-build-responsive-layout`)
  and oil's own `.claude/rules/` (`widgets.md`, `theming.md`, `localization.md`).

## Deliberately not used

- Wakil's `impeccable` and `wakil-brand` skills (oil-specific brand lives in `.claude/rules/` + `tokens.md`).
- A downloaded Chromium (system Chrome instead — saves disk).
- Dark-mode rendering (oil is light-only).
- Seeded multi-account / role flows (oil is a single-shop local-SQLite app — no accounts, roles or backend).
