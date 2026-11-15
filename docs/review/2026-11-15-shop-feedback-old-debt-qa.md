# Shop feedback and old debts — QA on the emulator

Target: branch `shop-feedback-old-debt` (PR #47), arm64 debug build on `emulator-5554` (Pixel, Android 16) ·
Runner: Maestro · Date: 2026-11-15

## First pass

Groups 00, 01 and 05–09, 116 flows: 8 groups' worth of failures, 12 flows in all. 08 passed 10/10, and the new
`old-debt-lands-on-statement-not-sales.yaml` passed in 07.

## Causes

None of the failures came from this branch.

| cause | flows | fix |
|---|---|---|
| Stale on main: #46 renamed the used-product switch «مستعمل (هالك)» and dropped its size | 00 smoke, 01 English, 03 (all used-oil flows), 04, 05 used-oil menu and edit, 06, 08, 09 low stock | `add_used_oil.yaml` taps the new label and fills name and «السعر»; rows read «بالقطعة · هالك · من غير مخزون», lines «قطعة» |
| Stale on main: more than one used product is allowed now | 03 `used-oil-switch-stays-once-one-exists`, `used-oil-stopped-keeps-its-name` (renamed from the opposite claims) | rewritten to the current rule |
| Stale on main: #46 made 03b refuse a price below cost | 09 `home-sale-below-cost-is-a-loss` | now asserts 03b's refusal naming the cost (this branch's message), sells at cost, and an expense makes the loss |
| Flow timing: a tap aimed before the screen settled, so text went to the wrong field | 05 restock refusals, restock cost, recount drop | tap the app-bar title to settle focus before the next field |
| Flow bug: tapping an RTL field mid-text left one letter after `eraseText` | 05 rename | tap the field's far edge and erase twice |
| Flaky once, passed on rerun with no change | 07 name required, 07 choose invoice | none |

## Second pass

All 31 affected flows, plus the whole 03 group: 31/31 pass.
