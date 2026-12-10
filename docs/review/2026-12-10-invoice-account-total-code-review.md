# Code review — the account total on an invoice sent on WhatsApp

Branch `invoice-account-total` (deaf33d..6840dae), reviewed by one fresh reviewer against the spec, the plan
and its Review Focus. Verdict: **ready with fixes**. Critical: none.

## Important — fixed

1. **07's «كشف حساب كامل» did quadratic work for a number it ignores.** It calls `getInvoice` once per
   invoice, and each call now runs `_owed`, whose correlated `_paid()` scanned `payment_allocations` per
   debt sale (`EXPLAIN QUERY PLAN`: `SCAN sales`, then `SCAN payment_allocations` per row). Synthetic data
   (30k sales, 15k allocations, a 100-invoice debtor): one `_owed` took 43 ms, so about 4.3 s per full
   statement on a Mac. Fixed with `CREATE INDEX IF NOT EXISTS payment_allocations_sale_id` in `beforeOpen`,
   beside `sale_lines_sale_id`: 1 ms. No schema change; every `_paid()` and the debts ledger benefit.
   Test: `opening indexes the lines and allocations by their sale` (RED → GREEN).

## Minor — deferred

1. The parity test never voids a sale whose collection also paid a live invoice (the corrections D1
   cascade). Both sides read the same flags, so the risk is low.
2. The spec says the caption is right "because it is built at the tap"; `owed` is read when 08 opens.
   Nothing can change the ledger while 08 is on top, so the behaviour is right and the wording is loose.
3. `owesOnOthers` on an invoice paid above its total, with `owed` 0, would add «… 0 ج.م». Unreachable
   through the UI's allocation caps and `CHECK (amount > 0)`; only a hand-edited restored copy gets there.

## Declined to judge

- A voided invoice on 08: the caption is built only behind «واتساب», hidden when voided. Nothing leaks.
- «ج.م.» followed by «. و»: the spec fixes the punctuation.
- The `compareTo` ruling in place of `Money.operator >`: equivalent.

## Strengths noted

`_owed` matches debts' `_Ledger` arithmetic, including the `left > 0` clamp that mirrors `Statement.open`.
The parity test compares against the real `watchStatement` after a real `voidSale` and `voidCollection`.
Sales still never imports debts in `lib/`; both captions are whole ARB sentences.
