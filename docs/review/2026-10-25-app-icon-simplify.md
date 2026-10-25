# App icon — /simplify

Target: `e91bb4a..2d92dec` on `app-icon`, with the review fix · Four read-only reviewers (reuse,
simplification, efficiency, altitude) · Date: 2026-10-25

## Applied

| file | change |
|---|---|
| `mipmap-anydpi-v26/ic_launcher.xml`, `drawable/ic_launcher_monochrome.xml` | The monochrome layer is the foreground (`@drawable/ic_launcher_foreground`), and the copied file is deleted. A launcher tints the layer, so only its alpha counts, and the foreground's alpha matches the old layer exactly at 864 px. Three reviewers raised it |
| `drawable/ic_launcher_background.xml`, `drawable/ic_launcher_foreground.xml` | `android:type="linear"` dropped; it is `<gradient>`'s default |
| `CLAUDE.md` | The icon paragraph shrinks to one sentence and a `Spec:` pointer, like every other built entry |
| `2026-10-25-app-icon-design.md` | D2 and D3 keep the decisions without the variant codes nobody can look up; the "vector-safe" bullet goes (minSdk 24 rasterises nothing) |
| `2026-10-25-app-icon-code-review.md` | Cut to the findings table and one line of what was checked, like the earlier reports |

## Skipped

- **A shared `@string` for the paths** (reuse). It is moot now that monochrome is the foreground.
- **`startColor`/`centerColor`/`endColor` for the G's gradient** (simplification). The other two gradients need
  `<item>` stops, so one form for all three reads better than saving two lines.
- **The background's first stop as `blue600` `#1F6FEB`** (reuse). It is about 5 units from `#2475EC`, but it
  would change art the owner approved.
- **A back-pointer in the release-readiness spec** (altitude). The new spec's D4 points forward, the same
  convention the export and settings specs use.
- **Efficiency.** Nothing found. The PNGs hold more than 256 colours, so a lossless palette is impossible, and
  lossless WebP would save 14.6 KB that only API 24–25 load. Nothing runs on the app's start path.

Full suite 1786 green, `flutter analyze` clean.
