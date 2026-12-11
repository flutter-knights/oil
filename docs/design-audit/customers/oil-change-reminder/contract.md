# Oil-change reminder: what the app's data supports

Source of truth: **origin/main** (`/Users/sameh/Documents/flutter_projects/oil`). The local checkout there is one commit behind (#48, `5e47aea`): read `git show origin/main:<path>` for `invoice.dart`, `sale_text.dart` and `sales_local_data_source.dart` (line numbers below are origin/main's). The design worktree's `lib/` is stale. The earlier `debts/reminder/` design answered a different question (collecting money) and is not used.

## 1. The feature

The shop **changes the oil itself** (the owner's answer), so an invoice with engine oil IS the oil change. For each car (plate) or customer, estimate the next change and bring him back. Two parts, chosen together by the owner:
- **A. At the sale:** 08 and the invoice's WhatsApp caption say roughly when the next change is due.
- **B. Later:** a list of who is due or late; the seller reminds each on WhatsApp (one tap on send; no server, no Business API).

## 2. What is stored today (verified)

| Fact | Where | Notes |
|---|---|---|
| Customer name | `customers.name` | required on every sale; **no unique constraint** (`customers_table.dart`); 03 links by folded name (`CustomerMatch.named`, `customer.dart:24`), so a spelling variant creates a second row |
| Customer phone | `customers.phone` | nullable, free text, not unique; written **only by a آجل sale or an old debt** (see §6.1); latest typed wins (`_customerId`, `sales_local_data_source.dart:441`) |
| Car plate | `sales.plate` | nullable; a **cash sale always stores null**, a آجل sale a non-empty plate, an old debt `''` |
| When he bought | `sales.createdAt` | back-datable (`SaleDraft.soldAt`; 03 opened from a past day on 02) |
| Voided | `sales.voidedAt` | flagged, never deleted; every aggregate read filters it |
| What he bought | `sale_lines` (`unit`, `qty`) → `products` | `brand`, `grade` (free text), `name?`, `sizeMl`, `usedOil`, `saleMode`; no oil-type column |
| How much | `sale_lines.qty` | `whole` = containers of `sizeMl`; `liter` = millilitres (see §7.2) |
| Old debts | `sales` row with **no lines**, plate `''` | never a visit (`db.hasLines()`, `app_database.dart:28`) |
| Invoice DTO | `InvoiceLine{name,brand,grade,sizeMl,unit,qty,unitPrice}`, `Invoice{createdAt,plate,customerPhone,owed,...}` | no `usedOil`, no product id, no customer id |

## 3. Gaps (what the data cannot say)

| Question | Answer | Consequence |
|---|---|---|
| Is a sale an oil change? | No flag. Derived: engine oil in a 3 to 12 L window (§5). | Rule shown as a proposal; one constant. |
| Mineral, semi or synthetic? | No field; grade is free text (`HX7`, `GTX`, `5w30` all exist). | Winter number picks the class; no SAE number = neutral default. Never shown as a fact. |
| Kilometres, car model | None. | Months only; no km anywhere. |
| The customer's own habit | Derivable from his own earlier changes per car. | Two or more changes: his median gap beats the default. |
| Who can be reminded? | Only keys with a usable phone, and **cash customers have none today** (§6.1). | 03 must ask for phone and plate on a cash sale that holds engine oil, else B has almost nobody. |
| Did he change it elsewhere? | Unknowable. | Gentle wording, never "you are late". |
| Was a reminder sent? | No log. WhatsApp opening is all the app can know (§7.7). | HydratedCubit map, schema stays v1, lost on reinstall, not in Drive copies. |
| Can the app message by itself? | No. Only `sendFile` (PDF) exists in `MainActivity.kt`. | Needs a native `sendText` (small). |
| Can the app alert the seller? | No: no `POST_NOTIFICATIONS`, no notification or scheduler dependency. | The list is pull-only; a morning notification is out. |

## 4. Binding data rules for designers

1. Every date is an **estimate**: «حوالين», «تقريبًا». The customer-facing text names a **month**; the seller's list may show the day.
2. Months only. No km, no odometer, no car model.
3. Key = **plate** when known, else the customer. A customer's plate-less visits join his only known plate; with two or more plates they form their own «عربية مش معروفة» key. Never merge two plates.
4. A key is **remindable** only with `whatsappNumber(phone) != null` (`-`, empty and garbage give null). Others show `CustomBadge(noPhone)` «بدون تليفون» (the 06 badge) and no send button.
5. A visit = a live sale (`voidedAt` null) whose engine oil totals 3 to 12 L (§5). Never an old debt, used oil, a piece or a filter alone, a 1 L top-up, or a bulk buy.
6. Two customer rows with one `whatsappNumber` get one send: group by that number when listing.
7. The seller always taps send. Never write «اتبعت»; the app only knows WhatsApp opened. The sheet may say «فتحت واتساب».
8. Customer-facing text is Arabic always, never shames, through `lookupAppLocalizations(Locale('ar'))`, names under `AppFormat.isolate`, never `pdfText`.
9. Imports: sales must not import debts. The new read lives in `SalesLocalDataSource`/`SalesRepository`; the pure rule in `products/model` (it reads grade text); a new `features/reminders` imports sales, products and settings; home may import reminders; nothing imports home.
10. No schema change, no new table or column; no new tab (the bar already holds 5, the Material maximum).
11. Dates add months with the `DateTime(y, m + n, d)` constructor, day clamped to the month's end; never a `Duration` (Egypt keeps summer time, as `ProfitPeriod`).
12. A back-dated invoice whose estimate is already past gets no A sentence.

## 5. Estimate rule proposed (constants in code; the owner confirms)

- **Engine oil** (per line): `grade` non-empty (used oil, pieces and filters store brand and grade empty) and none of these words in `fold(brand grade name)`: `atf dexron mercon cvt dct gear جير فتيس ناقل هيدروليك hydraulic شحم grease فرامل brake differential ديفرنس`. SAE read with `(?<!\d)(\d{1,2})\s*[wW]\s*-?\s*(\d{2,3})` on the digit-normalised, **unfolded** grade (folding glues `HX7 5W-30` into `hx75w30`, which reads as 75W-30). Second number up to 60 and first up to 25: engine. Second number 70 or more, or first 70 or more (75W-90, 80W-90, 85W-140): gear, excluded. No SAE number (`HX7`, `GTX`): engine unless a word above hits.
- **Litres** of an invoice: `whole` line = `qty * sizeMl / 1000`, `liter` line = `qty / 1000`, summed over engine-oil lines; a `whole` line with `sizeMl >= 10000` is a trade container and is skipped.
- **Visit** = litres from 3 to 12 (a 4 L jerrycan, 4 x 1 L, 4000 ml loose, a diesel 6 to 8 L). Below 3 L is a top-up and never moves the clock; above 12 L is a mechanic buying stock. Optional: any engine oil plus a piece whose folded name holds «فلتر» and «زيت» also counts. The shop changes the oil itself, but 03b sells 250/500/750 ml loose and 1 L bottles, so a floor is still needed. A motorbike or tuk-tuk change (about 1 L) is missed: the one number to raise or lower.
- **Interval by winter number** (assumption, about 1,000 to 1,500 km a month): 0W/5W synthetic 6 months; 10W semi 4; 15W, 20W, 25W and monograde mineral 3; no SAE number 4. Spoken in half months.
- **Own gap**: with 2 or more visits on the key, the median of his last 3 gaps, ignoring gaps under 21 days, clamped to 2 to 8 months.
- **Window** around the due date: «قرّب» from 14 days before, «معاده» on it, «متأخر» to 14 days after, «اتأخر شوية» to 90 days after, then **«قديم»**: out of the main sections, no send button by default.
- **A (at the sale)**: next = invoice date + interval from the invoice's own lines; no history needed. «حوالين شهر مايو» in the caption; «التغيير الجاي حوالين 12 مايو» on 08.

## 6. Verified corrections

1. **Cash sales carry no phone and no plate** (the largest). `new_sale_view.dart:244` shows plate and phone only inside «بيانات الآجل»; `new_sale_cubit.dart:194-196` sends `phone` and `plate` only when `isDebt`; `sales_local_data_source.dart:211` passes the phone only for آجل; `new_sale_cubit_test.dart:257` pins it. The old contract said plate was "nullable on a cash sale": it is always null. Today only a customer who once bought آجل (or has an old debt with a phone) is remindable. A needs no phone; B does.
2. **Local checkout is stale**: `Invoice.owed`, `owesOnOthers` and the four-way `whatsappMessage` exist only on origin/main (#48).
3. **Used oil** is stored `sizeMl = 0` like a piece (the `used_oil` column keeps its name); only an older build keeps its size; brand and grade always `''`. So `grade.isEmpty` excludes used oil, pieces and filters even from `InvoiceLine`, which has no `usedOil`.
4. **"Name required, same name = same customer"** is partly wrong: no constraint, match by `SearchText.fold`; a variant spelling splits him; a generic name («كاش») merges strangers.
5. **`print` in `_shared/icons.md`** is not in `AppIcons`; `AppIcons` also holds `whatsapp contact delete menu calendar scanBarcode torch` that file omits.
6. **No existing read fits**: `_periodSales` (`:486`) drops plate, phone, customer id and product text; `watchMonthCustomers` (`:60`) is a count; `getCustomers` (`:108`) lists plates and phones but no dates; `watchDebtors` is debts-only. A new join is needed.
7. **First-run flood is bounded**, not "every past customer": only keys with a phone list (§6.1), so at first run only past آجل customers show.
8. Confirmed as written: `customers.phone` and `sales.plate` nullable; `voidedAt` filters; old debt = no lines; `createdAt` back-datable; `sendFile` only; no notification permission or scheduler (`AndroidManifest.xml:3-7`, `pubspec.yaml`); `saleMode`/`qty` semantics; schema v1; Drive copies hold the sqlite file only.

## 7. Settled questions (evidence)

1. **Engine vs other.** Real grades: `5W-30 20W-50 10W-40 15W-40 0W-20 0W-30 0W-40 5W-40`, with words `GTX 20W-50`, `Vital Tech 5W-40`, `Quartz 9000 5W-40`, `Edge 5W-30`, `8100 5W-30`, `Helix HX7 10W-40`; typed lower case `5w30 20w50 10w40`; **no SAE number**: `Helix HX7` (`export_sheets_test.dart:243`), Maestro `HX7` and `GTX`. No gear or ATF product exists in any test, seed or flow (an `85W-30` grep hit is `⁨5W-30`, a bidi mark). Grade is free required text (`new_product_cubit.dart:271`); Arabic-Indic digits are possible, so normalise with `DigitsInputFormatter.normalizeDigits`. Brands: Castrol, Mobil, Mobil 1, Valvoline, Shell, Total, Wolf, Motul. Rule in §5; checked: `5W-30`, `20W-50`, `5W-30` for `HX7 5W-30`, `75W-90` gear, none for `Helix HX7`.
2. **Quantity.** `whole` qty = containers (`stockAfter`: `sealedQty - qty`); `liter` qty = ml (`line_unit.dart`: 750/500/250 ml are counts 0, -1, -2). Sizes in use: 1000, 4000, 5000, 20000 (old used oil), 500. A typical change is one 4 L jerrycan. A threshold is still needed: 3 to 12 L (§5).
3. **Reuse.** `_periodSales` joins sales, customers and lines but not products. New `getOilVisits()` in `SalesLocalDataSource` joins sales, customers, lines and products where `voidedAt` null, `sizeMl > 0`, `grade != ''`, returns plain rows folded in Dart like `_costed`; `SalesRepository` wraps it in `guard`. Use `.get()` on screen load and resume, not a `.watch()` over the whole history. `sale_lines_sale_id` is indexed; `sales` has no index on `customer_id` or `created_at` (fine at shop scale, no schema change).
4. **Invoice.** A needs only `Invoice.lines` and `createdAt`: a getter or an `InvoiceText` helper, no read. The customer's own gap would be one new `Invoice` field filled in `getInvoice` like `owed` (`:202`, `_owed` `:206`), plus `test/support/sales.dart`. Caption: add **one** suffix key (`whatsappNextOilChange`) appended to the four existing captions instead of an 8-way switch; it departs from "one key, one sentence" and needs approval. Voided invoices already hide «واتساب».
5. **Placement.** Home (01) gets a card and a route; 02 and 06 get nothing; 08 gets a callout; 03 gets an optional panel. Details in mobile-reference.md.
6. **First run.** Flood = keys with a phone whose last visit is older than interval plus 14 days, back to the age of the data (plus any back-filled sales). The main list caps at 90 days late and counts older ones under «قديم». A HydratedCubit `startedOn` hides anything due before the feature's first open; a reinstall resets it harmlessly because of the cap.
7. **WhatsApp.** `ACTION_SEND text/plain`, package `com.whatsapp.w4b` then `com.whatsapp`, extra `jid = <whatsappNumber>@s.whatsapp.net` (as `sendFile`) opens that chat with the text **prefilled in the composer**; the seller taps send. Without `jid` WhatsApp shows its own contact picker. `https://wa.me/<digits>?text=` through `launchExternalUri` also works with no native code but may open a browser page first. The app knows only that the intent started (a `bool`): no result, delivery or read. Log "opened" and offer «تراجع».
8. **Edge keys.** Multi-car: separate keys by plate (plates exist only from آجل). No plate: one key per customer, short gaps ignored. Two phones or a duplicate customer: group by `whatsappNumber`. Voided: never a visit (filtered in the new read). Old debt: no lines, never a visit; its `''` plate is not a plate.
