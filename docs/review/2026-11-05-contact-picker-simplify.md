# Contact picker — simplify

Target: the working tree of `contact-picker-phone-field` · Reviewer: `/simplify`, run inline over the four angles (the change is 150 lines) · Date: 2026-11-05

| angle | finding | status |
|---|---|---|
| reuse | `contact_phone.dart` repeats `whatsapp.dart`'s private `RegExp(r'\D')`. | **skipped**: one regex is cheaper than a public constant both files import |
| reuse | Four screens write `controller.value = TextEditingValue(text:, selection: collapsed)` by hand: `_syncPhone`, `_syncMinSealed`, `_scanBarcode` and now `ContactPhoneButton`. | **skipped**: an extension would change three files outside this diff |
| simplification | `contactPhone`'s first line wrapped `normalizeDigits(raw).replaceAll(…)` over three lines. | **fixed**: a local `ascii` |
| simplification | The two Egypt branches could share one. | **skipped**: the `0020` branch strips a stray `(0)`, the bare `20` branch needs the length check, so a merged form is longer |
| efficiency | The picker builds a `FlutterNativeContactPicker()` per tap; `onTap` closes over `context`, `pick` and `controller`. | **skipped**: the object is stateless and the closure lives as long as the button |
| altitude | `ContactPhoneButton` (`core/widgets`) imported `core/presentation/utils/contact_picking.dart`, which imports `core/widgets` back (`barcode_scanning.dart`), and defaulted `pick` to the plugin. | **fixed**: `pick` is a required `Future<String?> Function()`; 03, the shop sheet and the gallery pass `pickPhone` / `pickContactPhone` |
| altitude | 03's fix for the overflowing digits is a layout change, not a narrower button. | **kept**: the root cause is a half-width field; a smaller button would still clip 11 digits at 1.3× text |
