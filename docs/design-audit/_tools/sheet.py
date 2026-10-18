import sys
from pathlib import Path
from PIL import Image, ImageDraw

args = sys.argv[1:]
w = int(args.pop(args.index('--w') + 1)) if '--w' in args else 300
if '--w' in args: args.remove('--w')
cols_max = int(args.pop(args.index('--cols') + 1)) if '--cols' in args else 5
if '--cols' in args: args.remove('--cols')
out, files = args[0], [f for f in args[1:] if not f.endswith('_sheet.png') and '--sheet' not in f]
tiles = []
for f in files:
    im = Image.open(f).convert('RGB')
    h = int(im.height * w / im.width)
    tiles.append((Path(f).stem, im.resize((w, h))))
cols = min(cols_max, len(tiles))
rows = (len(tiles) + cols - 1) // cols
th = max(t.height for _, t in tiles)
sheet = Image.new('RGB', (cols * (w + 10) + 10, rows * (th + 30) + 10), 'white')
d = ImageDraw.Draw(sheet)
for i, (name, t) in enumerate(tiles):
    x, y = 10 + (i % cols) * (w + 10), 10 + (i // cols) * (th + 30)
    d.text((x, y), name[-40:], fill='black')
    sheet.paste(t, (x, y + 18))
sheet.save(out)
print(out)
