import html
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKIP = {'_tools', '_shared', 'maestro', '_groups'}
inv = json.loads((ROOT / '_inventory.json').read_text())
rows = {r['id']: r for r in inv['rows']}


def winner_of(screen_dir):
    d = screen_dir / 'decision.md'
    if not d.exists():
        return None
    m = re.search(r'Winner[^\n]*?variant-([abc])', d.read_text(), re.I)
    return m.group(1) if m else None


def img(path, label, cls=''):
    rel = path.relative_to(ROOT).as_posix()
    return f'<figure class="{cls}"><a href="{rel}"><img loading="lazy" src="{rel}" alt=""></a><figcaption>{html.escape(label)}</figcaption></figure>'


def before_shots(screen):
    b = screen / 'before'
    if not b.is_dir():
        return []
    for pat in ('_sheet.png', 'figma*.png', 'populated*.png', '*.png'):
        hits = sorted(p for p in b.glob(pat))
        if hits:
            return hits[:2]
    return []


sections = []
for feature in sorted(p for p in ROOT.iterdir() if p.is_dir() and p.name not in SKIP and not p.name.startswith('_')):
    cards = []
    for screen in sorted(p for p in feature.iterdir() if p.is_dir()):
        sid = f'{feature.name}/{screen.name}'
        meta = rows.get(sid, {})
        before = before_shots(screen)
        win = winner_of(screen)
        variants = []
        for v in sorted(screen.glob('variant-*.html')):
            letter = v.stem.split('-')[-1]
            shot = screen / 'renders' / f'{v.stem}--populated.png'
            if not shot.exists():
                light = sorted(p for p in (screen / 'renders').glob(f'{v.stem}--*.png') if '--sheet' not in p.name and '--ts' not in p.name)
                shot = light[0] if light else shot
            is_win = letter == win
            figs = img(shot, 'populated') if shot.exists() else ''
            variants.append(
                f'<div class="variant{" winner" if is_win else ""}"><h4><a href="{v.relative_to(ROOT).as_posix()}">Variant {letter.upper()}</a>'
                f'{" · winner" if is_win else ""}</h4><div class="shots">{figs}</div></div>'
            )
        docs = ' · '.join(
            f'<a href="{(screen / f).relative_to(ROOT).as_posix()}">{f}</a>'
            for f in ('audit.md', 'iterations.md', 'decision.md') if (screen / f).exists()
        )
        before_html = ''.join(img(b, b.stem.replace('__', ' · ')) for b in before) or '<p class="muted">audited from code</p>'
        cards.append(
            f'<article id="{sid}"><header><h3>{html.escape(meta.get("name_ar", screen.name))} <code>{sid}</code></h3><nav>{docs}</nav></header>'
            f'<div class="row"><div class="before"><h4>Before</h4><div class="shots">{before_html}</div></div>{"".join(variants)}</div></article>'
        )
    if cards:
        sections.append(f'<section><h2>{feature.name}</h2>{"".join(cards)}</section>')

page = f'''<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>oil — design audit</title>
<style>
:root {{ --bg:#F5F7FA; --fg:#111827; --muted:#6B7280; --card:#fff; --line:#E5E7EB; --accent:#1F6FEB; }}
body {{ margin:0; font:14px/1.5 system-ui, sans-serif; background:var(--bg); color:var(--fg); }}
main {{ max-width:1600px; margin:0 auto; padding:24px 16px 64px; }}
h1 {{ font-size:22px; margin:0 0 4px; }} h2 {{ font-size:18px; margin:40px 0 12px; }}
h3 {{ font-size:15px; margin:0; }} h4 {{ font-size:13px; margin:0 0 8px; color:var(--muted); font-weight:600; }}
code {{ font-size:12px; color:var(--muted); font-weight:400; margin-inline-start:6px; }}
article {{ background:var(--card); border:1px solid var(--line); border-radius:12px; padding:16px; margin-bottom:16px; }}
article header {{ display:flex; justify-content:space-between; gap:12px; flex-wrap:wrap; margin-bottom:12px; }}
nav a, h4 a {{ color:var(--accent); text-decoration:none; }}
.row {{ display:flex; gap:16px; overflow-x:auto; padding-bottom:4px; }}
.before, .variant {{ flex:none; border:1px solid var(--line); border-radius:10px; padding:10px; }}
.variant.winner {{ border:2px solid var(--accent); }}
.shots {{ display:flex; gap:8px; }}
figure {{ margin:0; }} img {{ width:180px; border-radius:8px; display:block; border:1px solid var(--line); }}
figcaption {{ font-size:11px; color:var(--muted); margin-top:4px; }}
.muted {{ color:var(--muted); }}
</style></head><body><main>
<h1>oil — design audit</h1>
<p class="muted">Before (Figma + code) → variants (HTML, rendered with Playwright) → winner. Light theme only. Tokens: <a href="tokens.md">tokens.md</a> · Inventory: <a href="screens.md">screens.md</a> · Shared components: <a href="components.md">components.md</a> · Progress: <a href="progress.md">progress.md</a></p>
{"".join(sections) or "<p>No screens processed yet.</p>"}
</main></body></html>'''
(ROOT / 'index.html').write_text(page)
print(ROOT / 'index.html')
