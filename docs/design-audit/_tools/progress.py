import re
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
rows, eff = [], Counter()
for d in sorted(ROOT.glob('*/*/decision.md')):
    sid = d.parent.relative_to(ROOT).as_posix()
    text = d.read_text()
    w = re.search(r'\*\*Winner:\*\*\s*variant-([abc])', text)
    e = re.search(r'(?:Estimated )?effort[^\n]*\n+\s*[-*]?\s*\**\s*([SML])\b', text, re.I) or re.search(r'effort[^\n]*?\b([SML])\b', text, re.I)
    tot = re.search(r'\|\s*\**%s[^\n]*?\|\s*\**(\d+)\**\s*\|\s*$' % (w.group(1) if w else 'x'), text, re.M)
    before = 'yes' if (d.parent / 'before').is_dir() and list((d.parent / 'before').glob('*.png')) else 'code only'
    rows.append((sid, w.group(1) if w else '?', tot.group(1) if tot else '', e.group(1).upper() if e else '?', before))
    eff[e.group(1).upper() if e else '?'] += 1

pm = ROOT / 'progress.md'
log = [l for l in (pm.read_text().splitlines() if pm.exists() else []) if l.startswith('- ')]
out = ['# Progress', '', f'All phases done for {len(rows)} surfaces. Gallery: `index.html` · components: `components.md` · roll-up: `_global-summary.md`.', '',
       '| Phase | Status |', '|---|---|',
       '| 0 Tooling | OK — `tooling.md`, `tokens.md`, `_tools/`, `_shared/` |',
       '| 1 Inventory | OK — `screens.md`, `_inventory.json` |',
       f'| 2 Capture | {sum(r[4] == "yes" for r in rows)} surfaces have a Figma before-frame; {sum(r[4] != "yes" for r in rows)} audited from code |',
       '| 3-6 Audit -> variants -> decision | every surface |', '',
       f'Effort: S {eff["S"]} · M {eff["M"]} · L {eff["L"]}', '',
       '| Surface | Winner | Score | Effort | Before |', '|---|---|---|---|---|']
for sid, w, t, e, b in rows:
    out.append(f'| [`{sid}`]({sid}/decision.md) | {w} | {t} | {e} | {b} |')
out += ['', '## Decisions logged'] + log
pm.write_text('\n'.join(out) + '\n')
print(len(rows), 'surfaces', dict(eff))
