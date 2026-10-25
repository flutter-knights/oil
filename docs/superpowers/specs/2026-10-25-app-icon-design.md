# Launcher icon and label

The app shipped with Flutter's default launcher icon and the label «الجنزوري». The owner asked for
an icon built on the G of "El Ganzory", and for the name under it to read "El Ganzory".

## What the owner decided (2026-10-24 and 2026-10-25)

- **D1 — The G is the Latin G of "El Ganzory"**, not the «ج» Egyptians say as G.
- **D2 — A heavy rounded-square white G on the app's blue, its open top-right corner holding an
  oil drop.** The owner picked it from a gallery of drawn variants.
- **D3 — The oil is bright red.** The drop is a radial gradient from `#F87171` through `#EF4444`
  and `red600` `#DC2626` to `red700` `#C42020`, with a small glint in `red050`. The owner preferred
  it to a deeper red and to a white-rimmed drop.
- **D4 — The label is "El Ganzory"** in every phone language. This replaces D3 of
  `2026-10-04-release-readiness-design.md` («الجنزوري»).

## How it is built

- **Adaptive icon** (API 26+): `mipmap-anydpi-v26/ic_launcher.xml` layers two vector drawables on
  the 108-unit canvas.
  - `drawable/ic_launcher_background`: a full-bleed linear gradient, `#2475EC` to `blue700`
    `#1360D8` to `#0B4BB3`.
  - `drawable/ic_launcher_foreground`: the G as one 12-unit stroke with a white-to-`blue050`
    gradient, the red drop and its glint.
  - The monochrome layer for Android 13's themed icons is the foreground itself. A launcher tints it,
    so only its opaque silhouette counts, and that is the G and the drop with a gap between them.
- Every part of the foreground sits inside the 33-unit safe circle (the farthest point is at
  31.5), so no launcher mask clips it.
- **API 24–25**: `mipmap-*/ic_launcher.png` at the five densities, rendered from the same layers
  at 1024 px, clipped to a circle and downscaled with Lanczos.
- The hex values live in the drawables, not in `AppColors`: `AppColors` is the Dart palette, and
  Android resources cannot read it.

## Out

- The recents title and the in-app name stay `appTitle` («محل الجنزوري للزيوت» / "El Ganzory Oil
  Shop").
- No custom splash: Android 12+ already draws the adaptive icon on its default splash, and the
  pre-12 `launch_background` stays Flutter's default, `?android:colorBackground` (white, black under
  the system dark theme).
- No Play Store 512 px icon or feature graphic: there is no store listing yet.
- No in-app logo, and no icon on the invoice or statement PDFs.

## Verification

- The two vector drawables, converted back to SVG, match the chosen design pixel for pixel at
  864 px, and the foreground's alpha matches the design's monochrome silhouette exactly.
- The debug APK's badging shows `label='El Ganzory'` and the adaptive icon, with all three layers
  compiled.
- Not verified on a device: the emulator holds another branch's build, so it was left alone.
