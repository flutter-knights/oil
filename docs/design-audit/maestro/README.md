# Maestro — attempted, not used as the baseline

Maestro 2.10.0 and the `Pixel_10_4` AVD are available, and `com.flutterknights.oil` is installed.
A capture was attempted (`capture.yaml`, non-destructive, no `clearState`). Two findings stopped it
becoming the "before" baseline:

1. **The emulator runs the out-of-scope test branch, not `main`.** The installed app shows the
   «صافي ربح النهارده» profit card — feature **#27**, which is unmerged (on the `test` branch with
   #26–#29). This audit is scoped to `main` (the `design-audit` worktree is cut from `main`), so the
   running app has screens and features the audited code does not. Capturing it would inject
   out-of-scope UI into the baseline.
2. Maestro's text selectors don't match Flutter's canvas-rendered Arabic nav labels without deeper
   `hierarchy` work, and cold start outran the tap timing.

Baseline therefore = **Figma (node `2067:2`) + code**, which matches `main`'s design. To capture the
real app later: install a `main`/`design-audit` debug APK, then drive by coordinate taps
(bottom-nav tab centres at x≈972/756/540/324/108, y≈2300 on the 1080×2424 AVD) + `adb screencap`.
