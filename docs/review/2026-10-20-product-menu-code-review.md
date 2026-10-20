# Visible ⋮ product menu — code review

Target: `recount...product-menu` · Reviewer: `/code-review` (max effort) · Date: 2026-10-20

**Verdict:** no correctness bugs. The sheet logic is correct for all four product states, the
`ProductAction` switch is exhaustive, routes/keys exist, and the ⋮ glyph (`0xe0b7`, Lucide
`ellipsis-vertical`) has a 48×48 target. 2 low findings.

| # | severity | finding | status |
|---|---|---|---|
| 1 | low | Long-pressing **directly on the ⋮** shows its tooltip rather than opening the menu (the button's Tooltip long-press recognizer wins the gesture arena over the tile's `onLongPress`). | **ruling: accept** — long-pressing an icon button to reveal its tooltip is standard; both a ⋮ **tap** and a long-press on the row **body** open the menu. Tap is the primary affordance. |
| 2 | minor | The `reactivate` l10n key («تفعيل») was orphaned — this commit removed its only user (the inline reactivate button), edit uses `reactivateProduct`. | **fixed** (removed from both ARBs + regenerated) |

Suite green, `flutter analyze` clean after the fix.
