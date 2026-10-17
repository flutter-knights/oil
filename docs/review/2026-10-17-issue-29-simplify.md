# Simplify — issue #29 (WhatsApp)

**Date:** 2026-10-17
**Scope:** `git diff main...HEAD` on `29-whatsapp-send-a-customer-their-balance-or-invoice-07-08` at `41831a3`, after
its code review. Generated files, ARB files and docs are left out.
**Method:** one reviewer made one pass over all four angles (reuse, simplification, efficiency, altitude), then applied
the findings that were clearly better. Every change keeps behaviour. `dart format` is clean and `flutter analyze` is
clean. `flutter test` passed 1356/1356 before (the code review's run after its fixes; `41831a3` adds only that report) and
1356/1356 after. `lib/`
lost 3 lines net, and the tests are the same length.

## Applied

| Finding (angles) | Change |
|---|---|
| 08 tested `state is InvoiceLoaded` twice: once to build a `number` local in `build`, and again in the action's `if` (simplification) | `if (state case InvoiceLoaded(:final invoice))`, then `if (whatsappNumber(invoice.customerPhone) case final number?)`. The local is gone. The pattern's `invoice` lives only inside the action, so it shadows nothing in the body's `InvoiceLoaded(:final invoice)` case. The collection `if (… case final x?)` is how `new_product_view` and `home_header` already bind a value |
| 07 computed `number` in `build` for every state and used it once (simplification, altitude) | An inner `if (whatsappNumber(phone) case final number?)` binds it where it is used. The outer `if` still tests "loaded, and something is owed". 07 and 08 keep one shape: the state first, then the number |
| `debt_text_test` wrote out the four-line message twice, once per amount (simplification) | A local `message(amount)`. Both expectations still compare the whole string with `equals`, so a swapped placeholder still fails |
| The spec quoted the old 07 and 08 conditions | Its two snippets show the new form, and the 08 builder note says why. The plan stays as executed |

## Skipped

- **One `_sendWhatsapp` for 07 and 08:** they share the Arabic lookup, the shop-name read and the launch, about five
  lines. Any shared home has to read `SettingsCubit`, and `core/` cannot import a feature. A helper in settings or
  sales would put WhatsApp in a feature that is not about it. The spec chose two (D6, D7), and the code review left it.
- **A shop-name getter for `settings?.shopName ?? appTitle`:** the same fallback is in `invoice_pdf.dart` and
  `home_view.dart`, both on `main`. One helper would mean touching code this branch did not change.
- **`AppLocales.arabic` in `lookupAppLocalizations(const Locale('ar'))`:** issue 6 made that change in tests. In
  `lib/`, the PDF and export lookups use the literal, and D4 and localization.md name that exact call. The two new calls
  match the code around them.
- **`Money.isPositive` for `.piasters > 0`:** `Money` has no such getter, and `main` writes `.piasters > 0` in seven
  places in `lib/`.
- **Renaming `dialerAnswers` in `statement_view_test`:** the branch's WhatsApp-failure test sets it, so the name is now
  narrower than what it does. But its declaration, its `setUp` line and the mock are on `main`.
- **A `test/support/` url_launcher mock and one `_chat`:** three files now mock the channel: `url_launching_test`'s
  `stubLauncher`, `statement_view_test` and `invoice_view_test`. Two of those mocks are on `main`, and each replies
  differently: a per-test future, a toggled flag, and always true. `_chat` is two lines in two files, which issue 6
  left alone for the same reason.
- **Sharing expected messages between a helper test and its view test** (`debt_text_test` with `statement_view_test`'s
  `_message`, and `sale_text_test`'s `head` with `invoice_view_test`'s `_debtMessage`): each file keeps its own whole
  string, so it fails on its own. `test/support/` holds models and fakes, not expected copy.
- **A guarded pattern on 07 (`case StatementLoaded(:final statement) when …`):** tried. `dart format` splits it over
  three lines around `:final statement,`, which reads worse than `is StatementLoaded && …`.
- **Efficiency:** nothing to change. `whatsappNumber` scans one short string per build, and 07 now calls it only when
  the statement has loaded and something is owed. The shop name is read on tap.
