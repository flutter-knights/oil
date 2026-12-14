# Maestro flows

End-to-end flows for the Android app, driven by [Maestro](https://maestro.dev) 2.10.

## Before a run

- An emulator or phone on adb (the suite was written on `emulator-5554`, 1080×2400).
- A debug build of `com.flutterknights.oil` installed on it. Maestro does not build or install it.
- Neither WhatsApp nor WhatsApp Business installed. The 11-export-share WhatsApp flows expect the system share
  sheet, which the app opens only when neither is there.
- No Google account on the device that has already let this build use Drive. The 12-backup-card flows expect
  «نسخ دلوقتي» and «استرجاع نسخة» to stop at the account picker, and they close it with back. Never pick an account.
- Maestro and adb on the path:

```bash
export PATH="$HOME/Library/Android/sdk/platform-tools:$HOME/.maestro/bin:$PATH"
export ANDROID_HOME="$HOME/Library/Android/sdk"
```

## Running

From the repository root, every flow under `flows/`, one folder, one flow, then one tag:

```bash
maestro test .maestro
maestro test .maestro/flows/00-smoke
maestro test .maestro/flows/00-smoke/02_cash_sale.yaml
maestro test --include-tags=smoke .maestro
```

Add `--test-output-dir=<dir> --debug-output=<dir>` to keep reports and screenshots out of
`~/.maestro/tests`. Never record video. Every flow starts with `launch_clean.yaml`, which wipes
the app's data, so flows are independent and may run in any order. The four smoke flows take
about nine and a half minutes.

## Layout

- `config.yaml` runs `flows/**` only, so helpers never run on their own.
- `helpers/` holds the reusable subflows, called with `runFlow` and `env`.
- `flows/00-smoke/` holds `01_products`, `02_cash_sale`, `03_debt_sale` and `04_expense`.
- `flows/14-oil-reminders/` covers the oil-change reminder: a sale with the switch on and its row on
  08, the switch left off, «ضيف تذكير» from 08, and a back-dated reminder due today sent from home's
  card, which opens `wa.me` in Chrome and moves under «تم التنبيه».
- `flows/15-reminder-kinds/` covers the engine and gearbox reminders: one sale of engine and gear oil asks
  twice and saves two rows on 08 (the gearbox one a year out, with its year), 1 L of ATF asks only for the
  gearbox and 1 L of engine oil asks for nothing, «تذكير جديد» saves an own-oil gearbox reminder listed as
  «زيت العميل», and 07's «ضيف تذكير» fills the customer and plates and warns of a past due day.
- `flows/16-suppliers/` covers supplier accounts: a new supplier with an opening balance, a taken name refused,
  an invoice with a paid-now part and an oldest-first payment refused above what is owed, and both voids.

New flows go in a numbered folder under `flows/`, one behaviour per file, tagged with the area
they cover. A flow calls helpers by a relative path, `../../helpers/<name>.yaml`.

## Helpers

| Helper | Env | Ends on |
| --- | --- | --- |
| `launch_clean` | none | 01 home, empty database |
| `go_tab` | `TAB`: home, sales, products, debts or settings | that tab |
| `add_oil_product` | `BRAND` `GRADE` `SIZE` `COST` `SEALED`, `MODE` whole, liter or both (default), `WHOLE_PRICE` unless liter, `LITER_PRICE` unless whole; optional `NAME` `BARCODE` `LOOSE` `MIN` | 04, snackbar «اتحفظ المنتج» |
| `add_piece_product` | `NAME` `COST` `PRICE` `COUNT`; optional `MIN` | 04 |
| `add_used_oil` | `NAME` `PRICE`; a name no other used product or piece holds | 04 |
| `add_expense` | `AMOUNT`; optional `NOTE` | 02, snackbar «اتسجل المصروف» |
| `sale_start` | `CUSTOMER` | 03 with the customer typed |
| `sale_add_line` | `QUERY` or `BARCODE`; optional `QTY` (1), `UNIT` whole or liter, `PRICE`, `SHORTAGE` add or stop | 03 with the line added, or 03c for `SHORTAGE: stop` |
| `sale_finish_cash` | none | 08 |
| `sale_finish_debt` | optional `PLATE` (س ب ع 2190), `PHONE`, `DOWN` | 08 |
| `sale_reminder_on` | optional `SPAN` (a chip such as أسبوعين), `PHONE` | 03 with the reminder on |
| `open_suppliers` | none | «حسابات الموردين» |
| `add_supplier` | `NAME`; optional `OPENING` | the suppliers list, or the sheet with its error |

Back from 08 returns to the tab 03 was opened from: home, when the sale began with `sale_start`.

## Writing flows

- No comments in a flow. Pass every number as a quoted string: `COST: '200'`.
- A text selector is a full-match regex over the text, hint and accessibility label. Merged
  labels join with `\n`, and names, brands, phones and plates sit inside Unicode isolates, so
  match them with `[\s\S]*Mobil 5W-30[\s\S]*`.
- Amounts read `1,900 جنيه` on screen; composed sentences say `ج.م`.
- Never `hideKeyboard`: with no keyboard up it presses back and leaves the screen. Tap the
  screen or sheet title instead.
- Tap a number field at `point: '95%,50%'` before `eraseText`, or the caret lands at the start.
- A switch row toggles only at `point: '9%,50%'`.
- 03 on a past day merges its title with «بتاريخ …», so tap it as `'بيع جديد(\n[\s\S]*)?'`.
- 08's reminder row exposes its title and its day as two nodes: match «معاد التغيير الجاي» and
  `'يوم [\s\S]* تقريبًا'` separately.
- After a list on the same screen grows, tap the screen title before tapping anything below it,
  or Maestro taps the old position.
