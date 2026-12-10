# Simplify — the account total on an invoice sent on WhatsApp

Four cleanup agents (reuse, simplification, efficiency, altitude) over deaf33d..ffa9d72.

## Applied

- `Invoice.owed` is `required`: the data source and `sampleInvoice` always pass it, and a default of zero
  would let a future caller silently say "owes nothing".
- The first balance test binds `getInvoice(second)` once instead of reading it twice.
- The parity test reads its product with `getById`, not a scan of `getAll`.
- Dropped the widget test that re-checked a caption already pinned by `sale_text_test.dart`; the two
  existing view tests still prove 08 sends whatever `whatsappMessage` builds.

## Skipped, with reasons

- **Move `owed` out of `Invoice` into `InvoiceCubit` / a `getOwed(customerId)`.** It would keep 07's full
  statement from paying for a number it ignores, but it adds a second repository call, a state field and
  its own failure path. After the `payment_allocations_sale_id` index one read is about 1 ms, and the spec
  chose the model. Revisit if 07's statement ever grows a batched read.
- **Fewer data-layer tests.** The plan pinned the voided, old-debt and sum cases at both layers on purpose:
  the parity test guards the two balance rules agreeing, the data tests name which rule broke.
- **Inline `settled`** in `_owed`: that exact expression made Dart infer `num` and fail to compile.
- **`fold<Money>`:** the type argument is needed, since the fold is the return of an async function.
- **Efficiency micro-wins** (run `_owed` beside the line query, sum in SQL, index `sales.customer_id`):
  each under a millisecond at one shop's size; the reviewer called none of them material.
- **A shared balance query with debts:** sales never imports debts; `owed_parity_test.dart` is the guard.
