# Launcher icon and label

The app shipped with Flutter's default launcher icon and the label «الجنزوري». The owner asked for
an icon built on the G of "El Ganzory", and for the name under it to read "El Ganzory".

## What the owner decided (2026-10-24 and 2026-10-25)

- **D1 — The G is the Latin G of "El Ganzory"**, not the «ج» Egyptians say as G.
- **D2 — A white G on the app's blue, with an oil drop worked into the letter.** Twenty-seven
  variants across eight directions were drawn, critiqued and ranked by three judges (reading at real
  size, fit with an oil shop, drawing quality) in a throwaway HTML gallery. The owner picked **F2**:
  a heavy rounded-square G whose open top-right corner holds the drop.
- **D3 — The oil is red.** The drop is filled with a radial gradient in the app's reds (`#F87171`
  to `red700` `#C42020`, through `#EF4444` and `red600` `#DC2626`), keeping F2's small glint, now
  in `red050`. Of the three reds shown (F2R bright, F2R2 deeper, F2R3 with a white rim), the owner
  took F2R.
- **D4 — The label is "El Ganzory"** in every phone language. This replaces D3 of
  `2026-10-04-release-readiness-design.md` («الجنزوري»).

## How it is built

- **Adaptive icon** (API 26+): `mipmap-anydpi-v26/ic_launcher.xml` layers three vector drawables
  on the 108-unit canvas.
  - `drawable/ic_launcher_background`: a full-bleed linear gradient, `#2475EC` to `blue700`
    `#1360D8` to `#0B4BB3`.
  - `drawable/ic_launcher_foreground`: the G as one 12-unit stroke with a white-to-`blue050`
    gradient, the red drop and its glint.
  - `drawable/ic_launcher_monochrome`: the G's stroke and the drop's path in one colour, for
    Android 13's themed icons. The gap between them survives, so the drop never merges into the G.
- Every part of the foreground sits inside the 33-unit safe circle (the farthest point is at
  31.5), so no launcher mask clips it.
- **API 24–25**: `mipmap-*/ic_launcher.png` at the five densities, rendered circle-masked from the
  same layers at 1024 px and downscaled with Lanczos, transparent outside the circle.
- The gradients are vector-safe (`aapt:attr` gradients, supported from API 24); the design uses no
  filter, mask or blend, so nothing is rasterised.
- The hex values live in the drawables, not in `AppColors`: `AppColors` is the Dart palette, and
  Android resources cannot read it.

## Out

- The recents title and the in-app name stay `appTitle` («محل الجنزوري للزيوت» / "El Ganzory Oil
  Shop").
- No custom splash: Android 12+ already draws the adaptive icon on its default splash, and the
  pre-12 `launch_background` stays white.
- No Play Store 512 px icon or feature graphic: there is no store listing yet.
- No in-app logo, and no icon on the invoice or statement PDFs.

## Verification

- The three vector drawables, converted back to SVG, match the chosen design pixel for pixel at
  864 px (the foreground with the background, and the monochrome layer).
- The debug APK's badging shows `label='El Ganzory'` and the adaptive icon, with all three layers
  compiled.
- Not verified on a device: the emulator holds another branch's build, so it was left alone.
