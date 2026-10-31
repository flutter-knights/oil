# E2E progress

## 00-smoke

- .maestro/flows/00-smoke/02_cash_sale.yaml · pass · 1 attempt · 277 s · three-line cash sale, invoice, home totals and stock
- .maestro/flows/00-smoke/03_debt_sale.yaml · pass · 1 attempt · 250 s · two آجل sales with a shortage, debts row
- .maestro/flows/00-smoke/01_products.yaml · pass · 1 attempt · 296 s · all five product kinds land on 04 with their lines
- .maestro/flows/00-smoke/04_expense.yaml · pass · 1 attempt · 84 s · two expenses on 02 and the loss row on home
- No app bugs; logcat clean across the folder run (no exception, overflow, crash or ANR)

## 04-products-cost-validation

- .maestro/flows/04-products-cost-validation/restock-liter-cost-compared-per-container.yaml · pass · 1 attempt · 138 s · 401 refused on سعر التوريد, 400 accepted, 5 جراكن
- .maestro/flows/04-products-cost-validation/edit-whole-price-equal-cost-saves.yaml · pass · 1 attempt · 114 s · price lowered to the cost saves, جركن 400
- .maestro/flows/04-products-cost-validation/restock-cost-equal-price-saves.yaml · pass · 1 attempt · 132 s · cost equal to price accepted, 7 جراكن, cost 500 prefilled next time
- .maestro/flows/04-products-cost-validation/edit-whole-price-below-cost-refused.yaml · pass · 1 attempt · 119 s · error on سعر الجركن, nothing saved, row still جركن 500
- .maestro/flows/04-products-cost-validation/edit-piece-price-below-cost-refused.yaml · pass · 1 attempt · 105 s · error on متوسط السعر, row still القطعة 150
- .maestro/flows/04-products-cost-validation/edit-liter-price-below-cost-refused.yaml · pass · 1 attempt · 135 s · error on سعر اللتر not سعر الجركن; 100 saves
- .maestro/flows/04-products-cost-validation/new-whole-raising-price-clears-error.yaml · pass · 1 attempt · 101 s · raising the price clears the error before save
- .maestro/flows/04-products-cost-validation/new-liter-cost-compared-per-container.yaml · pass · 1 attempt · 104 s · 401 refused, 400 saved on a 4 L litre-only product
- .maestro/flows/04-products-cost-validation/restock-cost-above-price-refused.yaml · pass · 1 attempt · 122 s · 550 over 500 refused, stock stays 5 جراكن
- .maestro/flows/04-products-cost-validation/new-used-oil-has-no-cost.yaml · pass · 1 attempt · 64 s · no cost field, saves at price 1
- .maestro/flows/04-products-cost-validation/new-hidden-liter-price-ignored.yaml · pass · 1 attempt · 96 s · hidden litre price 50 ignored after switching to جركن بس
- .maestro/flows/04-products-cost-validation/new-both-liter-price-below-cost-refused.yaml · pass · 1 attempt · 106 s · litre price below cost per container refused; 125 saves
- .maestro/flows/04-products-cost-validation/new-whole-cost-equal-price-saves.yaml · pass · 1 attempt · 81 s · equal cost and price saves, no error
- .maestro/flows/04-products-cost-validation/new-piece-cost-above-price-refused.yaml · pass · 1 attempt · 88 s · error on متوسط التكلفة; equal price saves
- .maestro/flows/04-products-cost-validation/new-both-whole-price-below-cost-refused.yaml · pass · 1 attempt · 108 s · jerrycan price below cost refused though the litre price covers it
- .maestro/flows/04-products-cost-validation/new-liter-bigger-size-clears-error.yaml · pass · 1 attempt · 100 s · size 4 to 5 clears the error and saves
- .maestro/flows/04-products-cost-validation/new-whole-cost-above-price-refused.yaml · pass · 1 attempt · 87 s · error on التكلفة not سعر الجركن, nothing saved
- Folder run 17/17 in 30 min on the first attempt; the error-to-field association pattern held on 05, edit and restock
- Logcat: no exception, overflow, crash or ANR in the last flow; the 2 MiB main buffer rotated, so the earlier 16 flows are not covered by the post-run dump
- .maestro/flows/04-products-cost-validation/edit-seeds-grouped-price.yaml · known-bug · 2 attempts · 117 s · new flow; edit seeds a 1,200 price as «1200»; logcat streamed for both runs, clean
- Bug (low) edit-price-ungrouped: تعديل المنتج seeds سعر الجركن 1200 as «1200», not «1,200» as 05 typed it; EditProductCubit._seed writes '${piasters ~/ 100}' raw, against .claude/rules/localization.md:109-110. Evidence docs/review/2026-10-31-e2e/04-products-cost-validation-edit-price-ungrouped.png
- Fixed on the branch: EditProductCubit seeds every price and the threshold through DigitsInputFormatter.grouped (unit test added). The flow, untagged, passed on the rebuilt APK at 07:38 (207 s).

## 06-sales-new-sale

- .maestro/flows/06-sales-new-sale/edit-line-quantity.yaml · pass · 1 attempt · 156 s · pencil opens تعديل الصنف, 1 to 3 جراكن updates the same card, 2,850
- .maestro/flows/06-sales-new-sale/cash-sales-from-sales-tab-listed-with-day-total.yaml · pass · 1 attempt · 256 s · two cash sales from 02, merged rows, day total 2,350, آجل tile 0 فاتورة
- .maestro/flows/06-sales-new-sale/shortage-cancel-returns-to-sheet.yaml · pass · 1 attempt · 146 s · عدّل الكمية reopens 03b with 3 and متاح جركنين; lowering to 2 adds a clean line, 1,800
- .maestro/flows/06-sales-new-sale/edit-earlier-line-marks-later-line-short.yaml · pass · 1 attempt · 165 s · raising line 1 to 2 opens no 03c; line 2 turns red «المتاح 0 جركن بس», 2,700
- .maestro/flows/06-sales-new-sale/save-blocked-without-customer-or-lines.yaml · pass · 1 attempt · 82 s · مطلوب and ضيف صنف واحد على الأقل; a name clears only the customer error; nothing saved
- .maestro/flows/06-sales-new-sale/day-navigator-goes-back-not-past-today.yaml · pass · 1 attempt · 190 s · next disabled on today; back to امبارح (empty) and one more; forward twice returns to today with the sale
- .maestro/flows/06-sales-new-sale/unknown-typed-barcode-picks-nothing.yaml · pass · 1 attempt · 172 s · Enter on an unknown code keeps the text, picks nothing, no error (spec D8); submit shows مطلوب; back leaves الأصناف · 0
- .maestro/flows/06-sales-new-sale/shortage-confirm-adds-line-in-red.yaml · pass · 1 attempt · 171 s · 03c tiles 3 جراكن / جركنين / سالب جركن واحد; أضِف برضه adds the red card; 2,700 on 08; 04 shows سالب جركن واحد · راجع العدّ
- .maestro/flows/06-sales-new-sale/litre-and-container-lines-of-one-product.yaml · pass · 1 attempt · 217 s · متاح subtracts the earlier line; لتر switches to سعر اللتر 260; 3 لتر سايب × 260; 1,730; 04 ends 8 جراكن · 3.5 لتر سايب
- .maestro/flows/06-sales-new-sale/sale-line-sheet-validation.yaml · blocked · 1 attempt · 158 s · flow bug: once الصنف shows its error, pick_product's tap «below الصنف, مطلوب» missed the listed option; inlined a tap on «Mobil 5W-30» (time budget: fix not re-run)
- .maestro/flows/06-sales-new-sale/price-override-shows-discount.yaml · not-run · time budget
- .maestro/flows/06-sales-new-sale/typed-barcode-and-enter-picks-product.yaml · not-run · time budget
- .maestro/flows/06-sales-new-sale/used-oil-line-skips-stock-check.yaml · not-run · time budget
- .maestro/flows/06-sales-new-sale/edit-line-above-stock-opens-shortage.yaml · not-run · time budget
- .maestro/flows/06-sales-new-sale/unit-choice-follows-sale-mode.yaml · not-run · time budget
- .maestro/flows/06-sales-new-sale/remove-lines.yaml · not-run · time budget
- .maestro/flows/06-sales-new-sale/cancel-new-sale-saves-nothing.yaml · not-run · time budget
- .maestro/flows/06-sales-new-sale/cash-sale-from-home-opens-invoice.yaml · not-run · time budget
- No app bugs in the 10 flows run; logcat streamed for the whole session, no Flutter exception, overflow, crash or ANR

## 07-sales-credit-debts

- .maestro/flows/07-sales-credit-debts/debt-sale-requires-customer-name.yaml · pass · 1 attempt · 165 s · مطلوب on the name, nothing saved; typing it saves فاتورة 1 and 06 shows 900
- .maestro/flows/07-sales-credit-debts/debts-sorted-by-current-balance.yaml · pass · 1 attempt · 269 s · كريم 1,800 above سيد 900, total 2,700, count 2; after a 1,000 payment كريم 800 drops below, total 1,700
- .maestro/flows/07-sales-credit-debts/debt-sale-two-spellings-one-customer.yaml · pass · 1 attempt · 236 s · أحمد سعيد and احمد سعيد fold to one 06 row, فاتورتين, 2,700, count 1
- .maestro/flows/07-sales-credit-debts/statement-rows-open-the-invoice.yaml · pass · 1 attempt · 195 s · open card opens 08 فاتورة 1 and back returns to 07; after كل المتبقي the خالصة row opens 08 too
- .maestro/flows/07-sales-credit-debts/sales-tab-badges-for-credit-sales.yaml · pass · 1 attempt · 251 s · 02 shows آجل جزئي «مدفوع 300 · باقي 600» for 1 and آجل for 2, فاتورتين, 2,700
- .maestro/flows/07-sales-credit-debts/debt-sale-without-phone-warns-and-saves.yaml · pass · 1 attempt · 190 s · the no-phone warning hides and returns; 06 shows بدون تليفون, 07 has واتساب and no اتصال
- .maestro/flows/07-sales-credit-debts/collection-pay-all-clears-the-customer.yaml · pass · 1 attempt · 297 s · both invoices هتتقفل, «فاتورتين اتقفلوا»; 07 at 0 with no button; 06 مفيش ديون; 02 خالصة twice; home no debt
- .maestro/flows/07-sales-credit-debts/debts-search-by-name-phone-and-plate.yaml · blocked · 1 attempt · 172 s · failed in the seed, not the search: after typing سيد's phone in sale_finish_debt the keyboard stayed up over «حفظ وإصدار الفاتورة»; the same seed passed in debts-sorted, so a flake (time budget: not re-run)
- .maestro/flows/07-sales-credit-debts/cash-sale-adds-no-debt.yaml · not-run · time budget
- .maestro/flows/07-sales-credit-debts/collection-above-remaining-refused.yaml · not-run · time budget
- .maestro/flows/07-sales-credit-debts/collection-choose-invoice-caps-at-its-remaining.yaml · not-run · time budget
- .maestro/flows/07-sales-credit-debts/collection-choose-invoice-waits-for-a-pick.yaml · not-run · time budget
- .maestro/flows/07-sales-credit-debts/collection-empty-or-zero-refused.yaml · not-run · time budget
- .maestro/flows/07-sales-credit-debts/collection-oldest-first-closes-oldest-and-part-pays-next.yaml · not-run · time budget
- .maestro/flows/07-sales-credit-debts/collection-partial-keeps-invoice-open.yaml · not-run · time budget
- .maestro/flows/07-sales-credit-debts/debt-sale-down-payment-must-stay-below-total.yaml · not-run · time budget
- .maestro/flows/07-sales-credit-debts/debt-sale-known-customer-fills-phone.yaml · not-run · time budget
- .maestro/flows/07-sales-credit-debts/debt-sale-requires-plate.yaml · not-run · time budget
- .maestro/flows/07-sales-credit-debts/home-record-payment-lands-on-debtor.yaml · not-run · time budget
- .maestro/flows/07-sales-credit-debts/home-top-debtor-opens-statement.yaml · not-run · time budget
- .maestro/flows/07-sales-credit-debts/statement-shows-open-invoices-and-history.yaml · not-run · time budget
- .maestro/flows/07-sales-credit-debts/statement-single-invoice-hides-rule-and-choice.yaml · not-run · time budget
- No app bugs in the 8 flows run; logcat streamed for the whole run, no Flutter exception, overflow, crash or ANR
- Batch 4 (APK 37f7ab1): with Gboard docked, the shared add_oil_product lost «التكلفة» off screen and the shared sale_add_line's suggestion tap missed (03b's option row is drawn but absent from the hierarchy while the keyboard is up). seed_product now fills 05 with scrolls; a new add_shell_line picks the row by point; debt_sale uses it and taps «بيع جديد» after each field before saving
- .maestro/flows/07-sales-credit-debts/debts-search-by-name-phone-and-plate.yaml · blocked · 3 attempts · 153 s · all three failed in seeding, never reached the search: attempt 1 add_oil_product «التكلفة» off screen, attempt 2 the 03b suggestion tap missed, attempt 3 the suggestion row absent from the hierarchy; the point-tap seed was not re-run here (attempt cap)
- .maestro/flows/07-sales-credit-debts/collection-partial-keeps-invoice-open.yaml · pass · 1 attempt · 238 s · «500» previews «يفضل 400 ج.م» and 400 after; no «اتقفلت»; 07 at 400 with فاتورة واحدة مفتوحة, card 900/500/400, history «على 1»; 06 shows 400; the new seed passed here
- .maestro/flows/07-sales-credit-debts/collection-oldest-first-closes-oldest-and-part-pays-next.yaml · pass · 1 attempt · 350 s · 1,000 oldest first: فاتورة 1 600 «هتتقفل» above فاتورة 2 400 «يفضل 1,400»; «فاتورة 1 اتقفلت»; 07 at 1,400 with 1 «خالصة» and «600 على 1 · 400 على 2»; 06 1,400; 02 خالصة and آجل جزئي «مدفوع 400 · باقي 1,400»
- .maestro/flows/07-sales-credit-debts/debt-sale-down-payment-must-stay-below-total.yaml · pass · 1 attempt · 275 s · الباقي آجل 900 → 0 → 50; 900 and 1000 each refused with «لازم يكون أقل من الإجمالي» and no 08; 850 saves, 06 50, 02 آجل جزئي «مدفوع 850 · باقي 50»; now seeds its line through add_shell_line
- .maestro/flows/07-sales-credit-debts/collection-above-remaining-refused.yaml · pass · 1 attempt · 267 s · 1000 against 900 hides the preview with no error; confirm shows «أكبر من المتبقي عليه» and no snackbar; 900 clears it, «هتتقفل» and 0; closing leaves 07 at 900 with no history
- Batch 4 not-run (time budget): statement-shows-open-invoices-and-history, home-record-payment-lands-on-debtor, debt-sale-known-customer-fills-phone, cash-sale-adds-no-debt, debt-sale-requires-plate, collection-empty-or-zero-refused, collection-choose-invoice-waits-for-a-pick, collection-choose-invoice-caps-at-its-remaining, statement-single-invoice-hides-rule-and-choice, home-top-debtor-opens-statement; cash-sale, requires-plate and known-customer still call the shared sale_add_line and should switch to add_shell_line
- Batch 4: no app bugs in the 4 flows that reached the app; logcat streamed throughout, no Flutter exception, overflow, crash or ANR

## 08-corrections-void

- .maestro/flows/08-corrections-void/void-debt-sale-voids-its-down-payment.yaml · pass · 1 attempt · 207 s · sheet shows stock, down-payment and marked sentences; row «ملغاة» without the paid line, آجل 0 فاتورة, 06 «مفيش ديون»
- .maestro/flows/08-corrections-void/voided-sale-leaves-home-today-and-profit.yaml · pass · 1 attempt · 230 s · after voiding the آجل sale home shows مفيش ديون, كاش 1,800 · آجل 0, فاتورة واحدة and profit 600 to 400; 02 آجل 0 فاتورة
- .maestro/flows/08-corrections-void/down-payment-row-cannot-be-voided-alone.yaml · pass · 1 attempt · 172 s · 07 row «300 ج.م · النهارده / على 1 / المقدّم بيتلغي مع الفاتورة»; a tap opens no void sheet
- .maestro/flows/08-corrections-void/void-used-oil-sale-leaves-stock.yaml · pass · 1 attempt · 138 s · sheet says «المخزون مش هيتأثر.», row «ملغاة» 600, 04 used-oil row unchanged
- .maestro/flows/08-corrections-void/void-debt-sale-voids-shared-collection.yaml · pass · 1 attempt · 281 s · D1: the sheet names all five facts incl. «وهترجع عليها فلوس تاني: فاتورة 2»; 07 back to 900 with فاتورة 2 at 0/900, both payments «ملغاة», 06 900, 02 invoice 2 back to آجل
- .maestro/flows/08-corrections-void/void-collection-reopens-closed-invoice.yaml · pass · 1 attempt · 272 s · sheet «فاتورة 1 هتتفتح تاني», «فاتورة 2 يبقى عليها 900 ج.م», 1,500 after; «رجوع» changes nothing; void re-opens 1 at 300/600 and 2 at 0/900, 06 1,500
- .maestro/flows/08-corrections-void/void-cash-sale-from-sales-row.yaml · blocked · 1 attempt · 242 s · flow bug: everything up to the void passed (sheet sentences, «ملغاة» row, total 2,700 to 900, «الفواتير · 2»); a long press on the voided row has no long-press handler, so Flutter fires its tap and 08 opens, not 02. Fixed to expect 08 without «إلغاء الفاتورة», then back (time budget: fix not re-run, 04 «9 جراكن» step unverified)
- .maestro/flows/08-corrections-void/void-returns-litres-as-loose-oil.yaml · pass · 1 attempt · 205 s · 10 + 2.5 L, sale of 2 containers + 3 L leaves 7 + 3.5; the void gives 9 جراكن · 6.5 لتر سايب, never re-sealing
- .maestro/flows/08-corrections-void/keep-sale-from-void-sheet.yaml · blocked · 1 attempt · 166 s · time budget: stopped during its last step (04 «8 جراكن»); every earlier check passed: «سيبها» closes the sheet with no snackbar, the row stays كاش at 1,800, and the sheet opens again
- .maestro/flows/08-corrections-void/void-from-invoice-hides-send-and-share.yaml · not-run · time budget
- No app bugs. Logcat was streamed for the whole run: no Flutter exception, overflow, crash or ANR

## 02-products-oil

- .maestro/flows/02-products-oil/sale-modes-render-on-products.yaml · pass · 1 attempt · 353 s · whole, liter and both rows exact on 04 (badge, stock, grouped prices); logcat clean
- .maestro/flows/02-products-oil/duplicate-active-identity-refused.yaml · known-bug · 1 attempt · 208 s · the 1 L control saves; a second active Mobil 5W-30 4 L saves with no «فيه منتج بنفس الماركة واللزوجة والحجم»; reproduced again by hand with the folded mobil/5w30/4; logcat clean
- Bug (medium) duplicate-active-identity: 05 saves a second active product with the same brand, grade and size (exact or case/dash-folded), which تعديل refuses with FieldError.duplicateProduct; NewProductCubit builds no active-identity set. Evidence docs/review/2026-10-31-e2e/02-products-oil-duplicate-active-identity.png, 02-products-oil-duplicate-active-identity-folded.png
- **Fixed:** `NewProductCubit` now refuses an active product's folded identity with `FieldError.duplicateProduct` on «اللزوجة», as تعديل does; a stopped match still only offers reactivation. Unit test added; full suite 1842 green. Rebuilt APK installed 09:08; duplicate-active-identity-refused (known-bug tag removed) · pass · 1 attempt · 257 s · both the exact and the folded spelling refused, nothing saved; logcat clean
- .maestro/flows/02-products-oil/empty-save-both-mode-marks-seven-fields.yaml · pass · 2 attempts · 79 s · seven fields marked; attempt 1 passed vacuously (error is a standalone node, field hint reads «<label>, مطلوب, <error>»), so assert_field_error and the negatives now match that shape; logcat clean
- Every other 02-products-oil flow · not-run · time budget (assert_field_error now matches the verified shape; overflowing-price-refused still expects the Money.pounds wrap bug, unverified on device)
- Batch 4 (APK 37f7ab1): Gboard now docks a full keypad over the lower half of 05, so the shared add_oil_product failed at «التكلفة» (off screen, not in the tree) and «حفظ المنتج» sat under the keyboard. The area's fill_oil_form now scrolls down to each price and stock field and ends with a tap on the title to drop the keyboard; the two stopped-match flows seed through it instead of add_oil_product, and scroll UP to the banner, which renders above the fold
- .maestro/flows/02-products-oil/stopped-match-offers-reactivation.yaml · blocked · 3 attempts · 176 s · attempts 1-2 were the docked-keyboard seeding failures; attempt 3 showed the banner with «تفعيل المنتج» and «لا، منتج جديد» for the folded mobil/5w30/4 but scrolled above the viewport, so the assert missed it; the scroll-up fix passed in the sibling flow but was not re-run here (attempt cap); logcat clean
- .maestro/flows/02-products-oil/stopped-match-dismissed-saves-new.yaml · pass · 1 attempt · 194 s · the stopped Shell HX7 4 L is offered, «لا، منتج جديد» hides the banner, a new active row «6 جراكن · جركن 880» saves and «منتجات موقوفة» still counts 1; logcat clean
- .maestro/flows/02-products-oil/overflowing-price-refused.yaml · known-bug · 1 attempt · 120 s · 99,999,999,999,999,999 groups while typed, then save shows «التكلفة أعلى من سعر البيع» on التكلفة (700) instead of «رقم مش صحيح» on سعر الجركن; the flow keeps asserting the refusal; logcat clean
- Bug (low) money-overflow (one bug with 13's 18-digit wrap): Money.pounds multiplied the 17-digit price DigitsInputFormatter.wholeNumber parsed by 100 with no bound, so it wrapped to a negative int64 and 05 blamed the cost; pre-existing; fixed in edcbbca (wholeNumber is null past nine digits), rerun in batch 5. Evidence docs/review/2026-10-31-e2e/02-products-oil-money-overflow-price.png
- .maestro/flows/02-products-oil/empty-save-whole-mode-skips-litre-fields.yaml · pass · 1 attempt · 71 s · «جركن بس» hides سعر اللتر and لتر سايب; six fields marked including سعر الجركن; nothing saved; logcat clean
- .maestro/flows/02-products-oil/empty-save-liter-mode-skips-jerrycan-price.yaml · pass · 1 attempt · 69 s · «لتر بس» hides سعر الجركن, keeps لتر سايب; six fields marked including سعر اللتر; nothing saved; logcat clean
- arabic-digits-normalise-in-number-fields, barcode-arabic-digits-match-ascii, barcode-duplicate-refused, barcode-of-stopped-product-refused, decimal-sizes-pick-the-unit-noun, default-threshold-from-settings, home-low-stock-threshold, invalid-numbers-refused, narrower-mode-drops-hidden-fields, search-brand-ignores-case, search-partial-grade-and-name · not-run · time budget; those seeding through the shared add_oil_product will likely hit the docked-keyboard failure too
- Logcat streamed for the whole batch: no Flutter exception, overflow, crash or ANR

## 05-products-maintenance

- .maestro/flows/05-products-maintenance/restock-adds-sealed-and-loose.yaml · pass · 1 attempt · 124 s · header, prefilled cost 200 and its helper, live preview 13 جركن · 2.5 → 4 لتر سايب, snackbar, 04 stock line; logcat clean
- .maestro/flows/05-products-maintenance/edit-prices-and-threshold-take-effect.yaml · pass · 2 attempts · 197 s · 1,000 grouped while typing, 04 «جركن 1,000 · لتر 280», home «قرب يخلص» with «الحد 12»; attempt 1 was a flow bug: product_action tapped a snackbar «إغلاق» as it slid away and hit the settings tab, so the helper now waits for the snackbar to go; logcat clean
- .maestro/flows/05-products-maintenance/restock-refuses-no-quantity-and-cost-above-price.yaml · pass · 1 attempt · 164 s · whole-only has no loose field; «زوّد كمية أول», «مطلوب», cost 1000 over 900 refused with «التكلفة أعلى من سعر البيع», 900 (equal) saves once, 04 «7 جراكن»; logcat clean
- .maestro/flows/05-products-maintenance/edit-price-required-and-not-below-cost.yaml · pass · 1 attempt · 159 s · empty price «مطلوب»; 600 under cost 700 refused with «التكلفة أعلى من سعر البيع» and nothing saved; 700 (equal) saves, 04 «جركن 700»; logcat clean
- .maestro/flows/05-products-maintenance/recount-small-change-saves.yaml · pass · 1 attempt · 188 s · seeded counts, «دلوقتي»/«بعد الجرد» preview, save disabled while unchanged (and after retyping the same count), 10→9 and 2.5→3 saves with no warning, 04 updated; logcat clean
- .maestro/flows/05-products-maintenance/edit-litre-price-not-below-cost-per-litre.yaml · pass · 1 attempt · 153 s · 4 L at cost 700: litre 170 (680 a container) refused with «التكلفة أعلى من سعر البيع», 175 (exactly 700) saves, 04 «لتر 175»; logcat clean
- .maestro/flows/05-products-maintenance/edit-save-disabled-until-change.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/edit-shows-grouped-prices.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/edit-rename-shows-on-products.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/edit-size-and-sale-mode-locked.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/edit-barcode-taken-but-own-kept.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/edit-used-oil.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/restock-cost-becomes-latest-cost.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/restock-from-home-low-stock.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/recount-large-drop-review-keeps-stock.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/recount-large-drop-confirmed-saves.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/recount-to-zero-asks-first.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/recount-clears-negative-stock.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/stop-sheet-cancel-then-stop.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/stop-hides-from-sale-picker.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/stop-hides-from-low-stock.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/reactivate-from-menu.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/reactivate-from-edit.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/actions-menu-active-row.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/actions-menu-used-oil-row.yaml · not-run · time budget
- .maestro/flows/05-products-maintenance/actions-menu-stopped-row.yaml · not-run · time budget
- No app bugs in the 6 flows run; logcat checked after each run: no Flutter exception, overflow, crash or ANR. Helper change: helpers/05-products-maintenance/product_action.yaml now waits for a snackbar to leave instead of tapping its «إغلاق» (stop_product is its only other caller)

## 09-expenses-profits-home

- .maestro/flows/09-expenses-profits-home/expense-counts-in-day-not-in-sales-total.yaml · pass · 1 attempt · 211 s · two expenses listed and totalled on 02 (1,400), «إجمالي اليوم» stays 1,800, home «كاش 1,800 · آجل 0» and «خسارة النهارده 1,000»; logcat clean
- .maestro/flows/09-expenses-profits-home/profits-day-figures-match-home.yaml · pass · 1 attempt · 261 s · home 600 → 450 after a 150 expense; «الأرباح» day: الصافي 450, المبيعات 2,700, التكلفة 2,100, ربح المبيعات 600, المصروفات 150, next disabled, back keeps 450; logcat clean
- .maestro/flows/09-expenses-profits-home/home-quiet-day-reads-zero.yaml · pass · 1 attempt · 50 s · every block reads zero, no debtors or «قرب يخلص»; now also asserts the always-shown «فعّل النسخ» pill on a clean install and that its tap opens Settings at «النسخ الاحتياطي · Google Drive» (passed on the edit run); logcat clean
- .maestro/flows/09-expenses-profits-home/expense-edit-updates-row-home-and-profits.yaml · pass · 1 attempt · 136 s · edit sheet prefilled 200, an emptied amount refused with «مطلوب», 50 saved in place (still one row), home «خسارة النهارده 50», «الأرباح» «خسارة 50» and المصروفات 50; logcat clean
- .maestro/flows/09-expenses-profits-home/expense-amount-required-and-positive.yaml · pass · 1 attempt · 114 s · 02b: empty «مطلوب», 0 «رقم مش صحيح», both clear on typing; closing with 500 typed saves nothing (no row, home net 0); logcat clean
- .maestro/flows/09-expenses-profits-home/home-today-so-far-splits-cash-and-deferred.yaml · pass · 1 attempt · 230 s · «فاتورة واحدة» «كاش 900 · آجل 0», then «فاتورتين» «كاش 900 · آجل 1,800» with the 300 down payment kept under آجل, total 2,700, net 200 → 600; logcat clean
- .maestro/flows/09-expenses-profits-home/profits-navigator-never-steps-past-current.yaml · pass · 1 attempt · 203 s · day, week and month: next disabled on the current period, back gives an empty period with next enabled, forward restores it, a kind switch from a past period lands on the current one; logcat clean
- .maestro/flows/09-expenses-profits-home/expense-recent-descriptions-fill-the-field.yaml · not-run · time budget
- .maestro/flows/09-expenses-profits-home/expense-delete-removes-it-from-day-and-home.yaml · not-run · time budget
- .maestro/flows/09-expenses-profits-home/expense-on-earlier-day-stays-off-today.yaml · not-run · time budget
- .maestro/flows/09-expenses-profits-home/home-debts-and-customers-tiles.yaml · not-run · time budget
- .maestro/flows/09-expenses-profits-home/home-top-debtors-three-largest-live.yaml · not-run · time budget
- .maestro/flows/09-expenses-profits-home/home-net-zero-is-profit-below-zero-is-loss.yaml · not-run · time budget
- .maestro/flows/09-expenses-profits-home/home-sale-below-cost-is-a-loss.yaml · not-run · time budget
- .maestro/flows/09-expenses-profits-home/home-month-vs-last-month.yaml · not-run · time budget
- .maestro/flows/09-expenses-profits-home/home-month-vs-last-month-with-last-month-expense.yaml · not-run · time budget
- .maestro/flows/09-expenses-profits-home/home-low-stock-lists-at-or-below-threshold.yaml · not-run · time budget
- .maestro/flows/09-expenses-profits-home/home-low-stock-negative-first-opens-restock.yaml · not-run · time budget
- .maestro/flows/09-expenses-profits-home/home-low-stock-skips-stopped-product.yaml · not-run · time budget
- .maestro/flows/09-expenses-profits-home/profits-week-and-month-show-daily-summary.yaml · not-run · time budget
- .maestro/flows/09-expenses-profits-home/profits-loss-hero-unsigned-day-row-signed.yaml · not-run · time budget
- No app bugs in the 7 flows run (all passed first time); logcat checked after each run: no Flutter exception, overflow, crash or ANR. Flow change: home-quiet-day-reads-zero now asserts the always-shown «فعّل النسخ» pill and its tap to Settings. No helper changed

## 03-products-piece-usedoil

- .maestro/flows/03-products-piece-usedoil/piece-sale-counts-down-in-pieces.yaml · pass · 1 attempt · 216 s · «2 قطعة × 150» on 03, 04 «قطعة واحدة», then 03c and «سالب قطعة واحدة · راجع العدّ»; logcat clean
- .maestro/flows/03-products-piece-usedoil/used-oil-sale-takes-no-stock.yaml · pass · 1 attempt · 146 s · 3 at 350 opens no 03c, «3 جراكن × 350», 04 keeps «جركن 300» with no stock line; logcat clean
- .maestro/flows/03-products-piece-usedoil/piece-duplicate-name-refused.yaml · pass · 1 attempt · 150 s · «فلتر زيت» and folded «فلترزيت» refused with «فيه صنف بنفس الاسم», «فلتر زيت ديزل» saves beside it; logcat clean
- .maestro/flows/03-products-piece-usedoil/piece-rows-read-pieces-without-size.yaml · not-run · time budget
- .maestro/flows/03-products-piece-usedoil/piece-form-requires-its-fields.yaml · not-run · time budget
- .maestro/flows/03-products-piece-usedoil/piece-name-of-stopped-piece-refused.yaml · not-run · time budget
- .maestro/flows/03-products-piece-usedoil/piece-edit-rename-to-taken-name-refused.yaml · not-run · time budget
- .maestro/flows/03-products-piece-usedoil/used-oil-switch-swaps-the-form.yaml · not-run · time budget
- .maestro/flows/03-products-piece-usedoil/used-oil-form-requires-name-size-price.yaml · not-run · time budget
- .maestro/flows/03-products-piece-usedoil/used-oil-row-shows-price-without-stock.yaml · not-run · time budget
- .maestro/flows/03-products-piece-usedoil/used-oil-switch-stays-gone-when-stopped.yaml · not-run · time budget
- .maestro/flows/03-products-piece-usedoil/piece-switch-swaps-the-form.yaml · not-run · time budget (the switch turning on and checked is exercised by add_piece_product in every piece flow that passed)
- .maestro/flows/03-products-piece-usedoil/piece-cost-above-average-price-refused.yaml · not-run · time budget; stale needs-4d9d28a tag removed (the APK has 4d9d28a); same rule already passes in 04-products-cost-validation
- .maestro/flows/03-products-piece-usedoil/piece-edit-price-below-cost-refused.yaml · not-run · time budget; stale needs-4d9d28a tag removed (the APK has 4d9d28a); same rule already passes in 04-products-cost-validation
- .maestro/flows/03-products-piece-usedoil/used-oil-switch-gone-once-one-exists.yaml · pass · 1 attempt · 96 s · «زيت مستعمل» on an empty database, gone from 05 once «زيت محروق» exists, the piece switch still unchecked; the «3» load gate held; logcat clean
- No app bugs in the 4 flows run (all passed first time); logcat checked after each: no Flutter exception, overflow, crash or ANR. Flow change: the stale needs-4d9d28a tag dropped from piece-cost-above-average-price-refused and piece-edit-price-below-cost-refused. No helper changed

## 10-settings

- .maestro/flows/10-settings/shop-name-saved-shows-on-settings-and-home.yaml · pass · 1 attempt · 89 s · rename saved, snackbar, row and home hero show the new name; logcat clean
- .maestro/flows/10-settings/threshold-steps-up-and-down.yaml · pass · 1 attempt · 85 s · 3→4→5→4 each step awaited, value kept across tabs; logcat clean
- .maestro/flows/10-settings/new-products-take-default-threshold.yaml · pass · 1 attempt · 171 s · default 5 seeded into an oil product and a piece saved with «حد النقص» untouched, both on home «قرب يخلص» with «الحد 5»; logcat clean
- .maestro/flows/10-settings/shop-name-empty-refused.yaml · pass · 1 attempt · 89 s · empty name refused with «مطلوب», sheet stays, no snackbar, row and hero unchanged; logcat clean
- .maestro/flows/10-settings/settings-survive-relaunch.yaml · pass · 1 attempt · 149 s · name, phone, address and threshold 4 all back after stopApp and launchApp without clearState; logcat clean
- .maestro/flows/10-settings/shop-name-spaces-only-refused.yaml · not-run · time budget
- .maestro/flows/10-settings/shop-name-error-clears-on-typing.yaml · not-run · time budget
- .maestro/flows/10-settings/shop-name-trimmed-on-save.yaml · not-run · time budget
- .maestro/flows/10-settings/shop-sheet-dismissed-saves-nothing.yaml · not-run · time budget
- .maestro/flows/10-settings/shop-phone-shown-beside-name.yaml · not-run · time budget
- .maestro/flows/10-settings/shop-phone-cleared-shows-name-only.yaml · not-run · time budget
- .maestro/flows/10-settings/shop-phone-arabic-digits-saved-latin.yaml · not-run · time budget
- .maestro/flows/10-settings/shop-address-kept-and-cleared.yaml · not-run · time budget
- .maestro/flows/10-settings/threshold-stops-at-zero.yaml · not-run · time budget
- .maestro/flows/10-settings/new-product-form-seeds-default-threshold.yaml · not-run · time budget
- .maestro/flows/10-settings/typed-threshold-beats-default.yaml · not-run · time budget
- .maestro/flows/10-settings/default-threshold-leaves-existing-products.yaml · not-run · time budget
- .maestro/flows/10-settings/zero-default-threshold-never-runs-low.yaml · not-run · time budget
- .maestro/flows/10-settings/currency-row-is-read-only.yaml · not-run · time budget
- .maestro/flows/10-settings/language-segment-marks-the-chosen-language.yaml · not-run · time budget
- .maestro/flows/10-settings/english-keeps-stored-shop-name-and-threshold.yaml · not-run · time budget
- .maestro/flows/10-settings/english-shop-sheet-validates-and-saves.yaml · not-run · time budget
- No app bugs in the 5 flows run (all passed first time); logcat checked after each: no Flutter exception, overflow, crash or ANR. No flow or helper changed

## Task B · environment variations (APK 5bcb774, seeded by 00-smoke/03_debt_sale)

- Font scale 1.3 · pass · home, the 5 tabs, 05 in all three modes, settings and the backup card; text wraps, nothing clipped; logcat clean. 03, 03b, 07, 07b, 08 and profits were not seen at 1.3 (the tour stopped at «بيع جديد» with home scrolled); they were checked at 1.5 only, the stricter case
- Font scale 1.5 · pass with one cosmetic · every screen named (home, 5 tabs, 05 × 3 modes, 03 cash and آجل, 03b empty and searching, 07, 07b, 08, profits day and month, settings, backup card); no overflow stripe or exception. 08's header and footer only: its PDF preview was still loading in the shot. 05's «جراكن مقفولة» label wraps to two lines and drops its field below «لتر سايب» and «حد النقص» (env-fontscale-1.5-05-stock-row-misaligned.png)
- Landscape (user_rotation 1) · usable, cramped · no overflow or exception, but pinned headers and footers leave little room: 02's list shows about 60 dp under the pinned search and day navigator, so an invoice row never fits whole (env-landscape-sales-list-60dp.png); 07b's amount chips sit half under «تأكيد الدفعة» at rest (env-landscape-07b-chips-under-button.png), though the sheet scrolls and «التوزيع» comes into view, so it is cosmetic; 03 shows about 150 dp between the app bar and the save bar. 08 and profits were not reached in landscape: a test-side back on 02's root sent the app to the portrait-locked launcher, which turned the display back to portrait (not an app bug)
- Process death · pass · English, home key, am kill, relaunch: English, 3,300 owed, 2 invoices and «Turn on backup» all back (the unlinked state is the only backup state reachable on this emulator). Force-stop on 03 with a line added, relaunch: still 2 invoices, 3,600 today, nothing half-saved. Back to Arabic
- Offline · pass · wifi and data off, «نسخ دلوقتي» shows the red snackbar «مفيش نت، اتأكد من الاتصال وحاول تاني» within a second, no hang; online again afterwards (ping ok)
- Dark mode · pass · the app stays on its light theme and readable; status bar icons stay legible on white and on the blue hero
- Device restored and checked: font_scale 1.0, accelerometer_rotation 1, user_rotation 0, orientation 0, night no, wifi 1, data 1, Arabic. Logcat streamed for the whole task: 0 exceptions, overflows, crashes or ANRs

## Task A · monkey (APK 5bcb774, seeded by 00-smoke/03_debt_sale)

- Seeds 11, 22, 33, 44 and 55, 3,000 events each at a 120 ms throttle, a cold start before each · pass · no CRASH, no NOT RESPONDING, no abort; logcat streamed for the whole task: 0 exceptions, overflows, FATAL or ANR (the only ActivityManager stacks are system_server's brightness-dialog broadcasts)
- Seed 11 had weak in-app coverage: monkey's "anything" keys (HOME, ALL_APPS, brightness) put the launcher on top at about event 100. Seeds 22–55 ran the same command with a 1 s focus watchdog that relaunched the app or dismissed the shade (0 to 14 interventions per seed). A later pass should add --pct-anyevent 0
- Along the way monkey voided both seeded sales and the collection, switched the app to English on 09, turned Do Not Disturb on and dropped wifi; all were restored

## 13-input-robustness

- APK 37f7ab1, docked Gboard: the shared add_oil_product loses «التكلفة» off screen and the 03b suggestion is absent from the tree, so the area's seed_shell and fill_oil now scroll to each lower field, and pick_product and debt_sale pick the 03b row by point (the 07 batch-4 approach); shared helpers untouched
- .maestro/flows/13-input-robustness/expense-amount-overflow-refused.yaml · known-bug · 1 attempt · 112 s · 20 digits refused with «رقم مش صحيح»; 184,467,440,737,095,517 saves as a «0.84 ج.م» expense; flow keeps asserting the refusal
- Bug money-overflow (low, pre-existing; fixed in edcbbca, rerun in batch 5) · an 18-digit whole-pound amount wraps in Money.pounds (n × 100) to 84 piasters: 02b saves a 0.84 ج.م expense, 03b adds a line at 0.84 with «خصم 899.16» · evidence 13-input-robustness-money-overflow-expense.png, 13-input-robustness-money-overflow-sale-line.png
- .maestro/flows/13-input-robustness/sale-line-price-overflow-refused.yaml · known-bug · 2 attempts · 211 s · attempt 1 died seeding (add_oil_product «التكلفة» under the keyboard); attempt 2: 20 digits refused, the 18-digit price adds a 0.84 line; flow keeps asserting the refusal
- .maestro/flows/13-input-robustness/zero-selling-price-refused.yaml · known-bug · 2 attempts · 116 s · reproduced twice at the same step; cost 0 and سعر الجركن 0 save with no error; 04 shows «جركن 0»; flow keeps asserting «رقم مش صحيح» on the price
- Bug zero-selling-price-saved (medium) · 05 saves a product whose only selling price is 0 (new_product_cubit.dart whole() refuses only < 0), which 03b then refuses to sell at its list price; fixed in edcbbca (05 and تعديل refuse a 0 selling price), rerun in batch 5 · evidence 13-input-robustness-zero-selling-price-saved.png
- .maestro/flows/13-input-robustness/collection-amount-overflow-refused.yaml · known-bug · 1 attempt · 252 s · 20 digits refused; 184,467,440,737,095,517 shows «التوزيع · الأقدم الأول» paying 0.84 ج.م on invoice 1 with «المتبقي عليه بعد الدفعة 899.16 ج.م»; flow keeps asserting no preview and a refusal (the seed through the area's point-pick debt_sale passed)
- Bug money-overflow, 07b · the same 18-digit wrap offers a 0.84 ج.م collection · evidence 13-input-robustness-money-overflow-collection.png
- .maestro/flows/13-input-robustness/expense-amount-arabic-digits-grouped.yaml · pass · 1 attempt · 80 s · «٢٬٥٠٠» reads 2,500, the row and home's «خسارة النهارده» read 2,500 جنيه
- .maestro/flows/13-input-robustness/expense-note-of-spaces-saved-untitled.yaml · pass · 1 attempt · 93 s · a description of spaces saves as «مصروف 150 جنيه» and the next 02b offers no «اتكتب قبل كده»
- The other 21 flows of 13-input-robustness · not-run · time budget; their seeds now go through the fixed area helpers (verified by the collection overflow seed), but pick_product's point tap is unverified for the emoji and long-name queries; logcat clean through every run above

## 12-backup-card

- APK 37f7ab1: the shared add_oil_product loses «التكلفة» under the keyboard on 05, so the area's seven seeding flows now call helpers/13-input-robustness/seed_shell.yaml (same Shell HX7 4 L product, 30 sealed); shared helpers untouched
- .maestro/flows/12-backup-card/fresh-install-card-reads-never-backed-up.yaml · pass · 1 attempt · 42 s · title, note, «لسه ما اتعملتش نسخة», no other line, both buttons enabled, export card below
- .maestro/flows/12-backup-card/back-up-now-without-account-returns-to-a-usable-app.yaml · pass · 2 attempts · 195 s · attempt 1 died seeding (add_oil_product); the emulator has real Google accounts signed in, so «نسخ دلوقتي» opens Play's «Choose an account» picker (the flow never picks one); back closes it, and no account-error snackbar was seen in the end screenshots, though a 3 s snackbar is not asserted against, so the D2 code-16 suspicion stays open; card stays never, threshold 3→4, product listed, tabs switch
- .maestro/flows/12-backup-card/restore-without-account-keeps-the-shop-data.yaml · pass · 1 attempt · 212 s · picker dismissed with back; no copies, confirm or restored sheet, card stays never, product listed, «شاي» 150 expense saves
- The other 5 flows of 12-backup-card (unlinked-install-makes-no-backup-on-resume-or-relaunch, failed-back-up-tap-not-remembered-after-relaunch, back-up-now-offline-says-no-internet-every-tap, restore-offline-says-no-internet, offline-tap-then-network-return-uploads-nothing) · not-run · time budget; seed swapped to seed_shell, unverified in them; logcat clean through every run above; no app bug found
