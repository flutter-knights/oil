# Code review — issue #29 (WhatsApp)

**Date:** 2026-10-17
**Scope:** `640df07..752389f` on `29-whatsapp-send-a-customer-their-balance-or-invoice-07-08` (9 commits, 28 files):
`whatsappNumber` and `whatsappUri` in `core/utils/whatsapp.dart`; `AppIcons.message`; `Invoice.customerPhone` read by
`getInvoice`; the four strings (`whatsapp` and the three messages, always Arabic); `StatementText.whatsappMessage` and
`InvoiceText.whatsappMessage`; the «واتساب» app-bar action on 07 and 08, reading the shop name on tap; the tests; and
the CLAUDE.md, architecture.md, state-management-patterns.md and localization.md updates. The fixes below, and this
report, follow on the same branch.
**Method:** a whole-branch review from three angles, one reviewer each: correctness, conventions (all seven rule
files), and tests (every row of the spec's Testing table). A sceptic challenged the one finding rated above minor;
the minors went unchallenged. Before the fixes, all three reviewers ran `dart format` (clean) and `flutter analyze`
(clean). The changed test files passed 121/121, and the full suite passed 1356/1356. The correctness reviewer's first
full run lost one test to `export_card_test`'s real-time share wait under load from sibling worktrees; that file passed
19/19 alone, and the rerun passed.
**Verdict:** ready to merge. No Critical or Important issue; the confirmed finding and four of the five minors were
fixed. The remaining minor duplicates a fixed one.

## Confirmed — fixed in `a59ad3b`

| # | Finding (angle) | Verdict | Fix |
|---|---|---|---|
| 1 | D2's "exactly 11 digits starting `01`" was pinned only on its positive side. Both pass-through numbers, «0223456789» and «1012345678», have 10 digits, so they never reach the 11-digit branch. A scratch run showed every case still passing with the length check removed, and again with the `01` check removed. Without the `01` check, «13812345678» would open `wa.me/203812345678`, a stranger's chat holding the customer's balance (tests) | Confirmed; the sceptic rated it **minor, not important**: the code matches D2 and nothing fails today | The pass-through test gains «0101234567» (D2's own mistyped example) and «02234567890» (11 digits, not `01`). Each mutant was applied to `whatsapp.dart` in turn and the new test failed: dropping the length check gave «20101234567», and dropping the prefix check gave «202234567890». The spec's Testing row lists both numbers |

## Minor (unchallenged)

| # | Finding (angle) | Outcome |
|---|---|---|
| 1 | The invoice messages' first line is only `AppFormat.isolate(shopName)`. Bidi (UAX#9 P2, and Android's first-strong heuristic, which picks a direction per paragraph) skips an isolate's contents when it picks a line's direction. So that line has no strong character and falls back to left to right in a WhatsApp set to English, while the Arabic lines under it align right. The isolate guards nothing there: the name is the whole line. 07 is unaffected, because «أهلًا يا» and «معاك» come before its names. Reasoned, not seen on a device (correctness; conventions raised the same) | **Fixed in `edd881c`.** The tests were changed first and seven failed, then `InvoiceText.whatsappMessage` was changed to pass the shop name bare. 07 keeps its isolates. localization.md now says a name alone on its line goes bare, and says why. The spec's D4, its `InvoiceText` snippet, its Testing row, the Risks line and the phone-run list were updated to match |
| 2 | The same first-line finding, raised from the conventions angle under localization.md's «RTL support is required» | Covered by #1 |
| 3 | `whatsappStatement` spelled «أهلاً», with the tanween after the alef. «شكرًا» in the same message, and every other tanween in `app_ar.arb`, puts it on the letter before (conventions) | **Fixed in `5be0e55`.** The tests were respelled first and five failed. The ARB now reads «أهلًا» (U+0644 U+064B U+0627, the same order as «شكرًا»). `flutter gen-l10n` regenerated the one line in `app_localizations.dart` and `app_localizations_ar.dart`. `whatsapp_test`'s sample message and the spec's five quotes follow. The plan stays as executed |
| 4 | CLAUDE.md said `whatsappNumber` "turns `01…` into `201…`", but only an exactly 11-digit `01…` is converted (conventions) | **Fixed in `25eceee`:** "turns an 11-digit `01…` into `201…`" |
| 5 | D7 had no test: «واتساب» stays while the PDF preview shows its error. The PDF-failure test pumped an invoice with no phone, so the button never drew (tests) | **Fixed in `7d1649c`.** The test pumps and re-pushes `_withPhone` and expects the button beside the error. No natural mutant exists, because the actions read only `InvoiceLoaded`. To show the assertion is not empty, it was run first with the old no-phone invoice, and it failed |

## Refuted

None.

## What the reviewers checked and found sound

- **Placeholders:** the order in the three generated methods matches each helper's call:
  - `whatsappStatement(name, shop, amount)`;
  - `whatsappInvoice(shop, number, total)`;
  - `whatsappDebtInvoice(shop, number, total, paid, remaining)`.

  The tests compare whole messages with `equals`. The names differ (أحمد سعيد, زيوت التحرير), and so do the amounts
  (3,090, 1,000, 2,090), so a swapped placeholder fails a test. `number` is an `int`, so swapping it does not compile.
- **Encoding:** `whatsappUri` uses `Uri.encodeComponent`, so the URL carries `%20` and `%0A` and never a `+`. `& # + ? = %`
  arrive whole. Both views build the URL through `whatsappUri`. The view tests only decode it, so a view that built
  its own URL would pass them; this was not reported, because the encoding is written once.
- **When the action hides:**
  - 07: while loading, with no phone, with «-» (the dial only), and at a zero balance, both on first load and live
    after a collection.
  - 08: while loading, on error, and with no usable phone.
  - «اتصال» comes before «واتساب» in tree order, in both languages.
- **The shop name** is read with `context.read` inside the tap handler (D8). The statement router test provides no
  `SettingsCubit`, so a read at build time would throw there.
- **`Invoice`'s callers:** `getInvoice` is the only production constructor, so no other path drops `customerPhone`.
  No table or schema changed, so backup restore's column check is unaffected.
- **Icon and manifest:**
  - `AppIcons.message` is `0xe116`, `message-circle` in `lucide_icons_flutter` 3.1.20's `codepoints.json`, and
    `assets/fonts/Lucide.ttf` is byte-identical to that package's font.
  - `AndroidManifest.xml` is untouched (D1). In url_launcher_android 6.3.33, `launchUrl` is a bare `startActivity`;
    only `canLaunchUrl` resolves an activity, and nothing in the app calls it.
- **Conventions:** kit widgets only (`CustomIconButton` with a tooltip, in `AppScaffold.actions`). There are no
  hand-written comments and no annotations the compiler infers. The new debts → settings import is the app-scoped
  exception. Both 320-wide, 1.3× tests now draw the button and call `expectMeetsGuidelines` in both languages.

## Rulings taken during the run

- The confirmed finding went in as **minor**, on the sceptic's reading: the code matched D2, and the gap was a test.
- Minors 1 and 2 are one finding seen from two angles. It was fixed once.
- The invoice's shop name goes bare rather than staying isolated with only a phone-run note. Alone on its line, the
  isolate protects nothing and can only cost that line its direction. A Latin shop name still gets its own direction,
  which is right for that line.
- The plan is left as executed; the spec, localization.md, CLAUDE.md and this report carry the changes.

## Left alone

- 07's and 08's near-duplicate `_sendWhatsapp` is the spec's choice (D6, D7).
- `AppIcons.share`'s codepoint was already so on `main`.
- Ragged line wraps in the doc edits are cosmetic.
- No view test pins a digit-less phone hiding 08's action. `whatsapp_test` covers it in the helper, and 08's condition
  is `whatsappNumber(...) != null`.

## Checks after the fixes

| Check | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | 350 files, 0 changed |
| `flutter analyze` | No issues found |
| `flutter test` | 1356 passed, 0 failed (no test was added; the fixes add assertions to existing ones) |

## Not run here

The phone run on `test` after the merge (spec, "Before the PR"):

- 07 for a debtor typed «010…» opens their chat with the message.
- 08 opens the chat from 07, from 02, and straight after a آجل sale on 03.
- A cash sale to a new customer shows no «واتساب».
- With WhatsApp disabled, the browser opens wa.me.
- In a WhatsApp set to English:
  - 08's first line, the shop name, aligns right with the lines under it;
  - 07's isolation marks are invisible.
