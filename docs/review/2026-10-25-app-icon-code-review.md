# App icon — code review

Target: `e91bb4a..2d92dec` on `app-icon` · Two fresh finders (Android resources; docs and conventions), each
finding challenged by a sceptic · Date: 2026-10-25

1 finding (raised by both finders): fixed.

| # | severity | file | finding | status |
|---|---|---|---|---|
| 1 | low | `2026-10-25-app-icon-design.md` | The spec said the pre-12 `launch_background` "stays white". With minSdk 24 the only compiled one is `drawable-v21`'s `?android:colorBackground`, and the night `LaunchTheme` inherits `Theme.Black.NoTitleBar`, so an Android 10–11 phone in dark mode shows black. Confirmed in the APK; the behaviour is old, the sentence was false. | **fixed**: the spec names `?android:colorBackground` (white, black under the system dark theme) |

Checked against the debug APK (`aapt2`): the vectors match the design pixel for pixel, the monochrome layer is
skipped safely below API 33, nothing sits outside the safe circle, the PNGs resolve on API 24–25 and the adaptive icon on 26+,
nothing overrides the new drawables, and the label is "El Ganzory" in every locale with no code reading it.

Full suite 1786 green, `flutter analyze` clean.
