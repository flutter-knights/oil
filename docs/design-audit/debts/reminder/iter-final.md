# reminder: final build (`final-reminder.html`)

Skills invoked: `frontend-design:frontend-design`, `design:ux-copy`. Built from `variant-b.html` (06, chips, rule, due-empty, snackbar) and `variant-a.html` (07 hero, bubble) per `final-spec.md`. Generated in chunks from a scratchpad script; the HTML is the deliverable.

## Plan and review
- Brand fixed. Boldness spent in two places only: the «محتاجين تذكير (5)» chip and 07's tonal-green «فكّره» beside the blue «تسجيل دفعة». Everything else is today's 06/07.
- Cut from the variants: the «اتفكّروا» chip, the app-bar WhatsApp icon, the tone and PDF switches, the shop-phone line, «اتبعت».
- Due is never colour alone: clock becomes alert icon, bold amber text, a «محتاج تذكير» badge on `list`, the chip count, and the «فكّر» button on `due`.
- «فكّر» is a sibling of the row tile (`.drow > .tile + button`), 48px, so the tile's tap area never contains it.

## Copy (ux-copy)
Rule «أقدم فاتورة عدّت 30 يوم، ومحدش فكّره آخر 7 أيام»; empty «مفيش حد محتاج تذكير دلوقتي» + next «يوم 16 ديسمبر، بعد 6 أيام»; sheet «تبعت إيه على واتساب؟» with «تذكير بالحساب» first; composer caption «أول تذكير، فالرسالة خفيفة»; note «وإنت اللي بتدوس إرسال»; snackbar «اتسجّل تذكير ورشة الحاج مجدي» + «تراجع»; hero «لسه ما اتفكّرش» then «اتفكّر النهارده». Proposal labels: dashed «مقترح» / «التذكير مقترح» on 06 and the 07 hero.

## Iterations (3 of 3 max used 2)
1. First render: script tag unclosed (blank frames). Fixed the tail; 8 states render, exit 0. Rule line wrapped to 3 lines, chip counts read «( 5 )» inside `bdi`. Shortened the rule, dropped the `bdi`.
2. Probes (list, due, statement, composer): contrast failures 0, targets under 48 = 0, overflow 0, Arabic-Indic digits 0, phones LTR (Range test, 0 reversed). 1.3x of due and composer: composer clean; due names wrap at 1.3x because the 65px «فكّر» column sits beside the amount (accepted, nothing clips).

## Known
- Probe flags `competingPrimaries` on 07 (blue «تسجيل دفعة» + tonal «فكّره»): intended, the tonal one is not a primary.
- «خالصة» badge uses on-surface text with a green check (the kit's green700 on green050 is 4.47:1).
- `list` shows no «فكّر» buttons (phase 2, `due` only); each row's third line is present in both.
