# settings/whatsapp-message — final

Skills invoked (Skill tool): frontend-design:frontend-design, design:ux-copy, uxkin:no-ui-slop, audit-suite:make-interfaces-feel-better.
Sources read: brief.md, tokens.md, icons.md, shipped settings_view.dart + shop_sheet.dart, widgets.md, before/figma.png (settings), final-whatsapp.html (chat look).

## Plan (frontend-design, kept short)
- Color: page grey050, cards white + grey200 border, blue600 primary for switches/save, green700 ink only for the WhatsApp icon (tone: WhatsApp = success), red700/red600 for the error only.
- Type: Cairo only; row title semi 0.875rem, subtitle regular 0.75rem, sheet title bold 1.125rem (AppBottomSheet), bubbles 0.8125rem.
- Layout: the new card copies the shipped DividedList anatomy (title row with icon like the backup card, two switch rows, one chevron row). The sheet copies the shop sheet (handle, bold title, field, footer with primary + ghost). One memorable thing: the live preview bubble, the owner sees exactly what the customer reads.
- Principles: no new components beyond the kit; the switch is the same raw Material 3 Switch 05 already uses; no decoration; disabled row says why instead of dimming with opacity.

## Plan review against the brief
- Generic risk: a settings card of three toggles with icon tiles. Changed: no icon tiles (shipped rows have none), the card's one icon is the header's, and the preview bubble is the only visual flourish.
- Risk: dimming the text row with opacity fails AA. Changed: grey500 title (still 4.8:1 on white) plus a reason line, no chevron.
- Decision: «settings-off» draws both switches off, because the brief disables the row only when both are off.

## Iterations (3 of 3 max used: 2 rebuilds, 1 contrast pass)
- 1: first render: sheet states missing from render.mjs montage (its filter drops any png containing "--sheet", and the state named `sheet` collides with the montage name). Rendered each state in its own run and built my own boards (`--board`, `--board--ts1.3`). Messages: time floated on the first line and the doc meta used a middle-dot chain; moved the time to the last line (inside the bold line or after the text) and cut the meta to «صفحة واحدة».
- 2: sheet states showed only the shop and preferences cards behind the scrim; scrolled the host so the «رسالة الواتساب» card sits under the sheet, the owner sees the row he tapped.
- 3: measured contrast on every state (script): only the disabled «حفظ» in sheet-error failed (3.90:1, grey500 on grey200). Changed it to grey500 on the grey050 page with a grey200 border (passes 4.5:1).

## Decisions
- settings-off draws both switches off: the row is disabled only when both are off (brief), so one switch off alone would not dim it.
- Disabled row: grey500 title, no chevron, reason «شغّل أي مفتاح من اللي فوق الأول». No opacity.
- Error sheet: «حفظ» disabled, preview replaced by a hint, «إدراج المبلغ» stays the fix. «رجّع الأصلي» is disabled only while the text equals the default.
- Case 4 on messages is an آجل invoice (3,090, الباقي 2,090) for a customer who owes nothing else, so no line: his balance is already the الباقي.
- Card icon is Lucide message-circle in success ink (WhatsApp tone is success); Font Awesome's WhatsApp glyph is not in this pass's font set.
- Hydrated storage (user request): the three values (two bools, one string) live in a HydratedCubit, nothing in the database.
- Risk: «فاتورة 1065 - 10-12-2026.pdf» mixes Arabic, digits and Latin, so WhatsApp's own bidi may reorder the file name; drawn with the number part isolated left-to-right.
