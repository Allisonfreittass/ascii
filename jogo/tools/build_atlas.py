"""Gera o atlas de glifos e a LUT de rampas por material.
Uso: python3 tools/build_atlas.py <fonte.ttf>
Saída: render/ascii/glyph_atlas.png, render/ascii/ramp_lut.png, render/ascii/glyphs.json"""
import sys, json
from PIL import Image, ImageDraw, ImageFont, ImageStat
FONT = sys.argv[1] if len(sys.argv) > 1 else '/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf'
CW, CH = 24, 42           # célula do atlas (3x a célula de tela 8x14)
COLS = 16
# rampas por material (do mais vazio ao mais cheio) — ver tecnico/render-ascii.md §4
RAMPS = {
    0: " .'",               # céu
    1: " .'`:;",            # névoa
    2: " .:-+=*#%@",        # pedra
    3: " .-=:+x",           # madeira
    4: " .-~=",             # água (horizontal)
    5: " .,'\";:|/\\",      # vegetação (traços)
    6: " .:-=+oO0@",        # personagem
    7: " .:;%&",            # tecido
    8: " .:!|I#",           # metal
}
EDGES = "|_/\\-"
# glifos extras (referências: as massas de texto das pedras e copas, "$&8%@zxcvn")
EXTRA = "$8BMWNQXzcvunrmswaeZhkdpqt1i?<>()"
SPECIAL = "*"
font = ImageFont.truetype(FONT, 34)
def ink(c):
    im = Image.new('L', (CW*2, CH*2)); ImageDraw.Draw(im).text((CW//2, CH//4), c, fill=255, font=font)
    return ImageStat.Stat(im).mean[0]
# rampas reordenadas por tinta medida (mantendo o espaço primeiro)
ramps = {}
for m, s in RAMPS.items():
    chars = [c for c in dict.fromkeys(s) if c != ' ']
    ramps[m] = [' '] + sorted(chars, key=ink)
glyphs = list(dict.fromkeys([' '] + [c for r in ramps.values() for c in r] + list(EDGES) + [SPECIAL] + list(EXTRA)))
rows = (len(glyphs) + COLS - 1) // COLS
atlas = Image.new('L', (COLS*CW, rows*CH), 0)
d = ImageDraw.Draw(atlas)
for i, c in enumerate(glyphs):
    x, y = (i % COLS)*CW, (i // COLS)*CH
    bb = d.textbbox((0, 0), c, font=font)
    w = bb[2]-bb[0]
    d.text((x + (CW - w)//2 - bb[0], y + 2), c, fill=255, font=font)
atlas.save('render/ascii/glyph_atlas.png')
# LUT: 16 passos x 16 materiais, valor = índice do glifo
STEPS = 16
lut = Image.new('L', (STEPS, 16), 0)
for m, r in ramps.items():
    for s in range(STEPS):
        lut.putpixel((s, m), glyphs.index(r[min(len(r)-1, int(s/STEPS*len(r)))]))
lut.save('render/ascii/ramp_lut.png')
json.dump({'cols': COLS, 'rows': rows, 'glyphs': ''.join(glyphs),
           'edges': {c: glyphs.index(c) for c in EDGES}, 'star': glyphs.index(SPECIAL),
           'ramps': {m: ''.join(r) for m, r in ramps.items()}}, open('render/ascii/glyphs.json', 'w'), ensure_ascii=False, indent=1)
print(len(glyphs), 'glifos,', rows, 'linhas'); print({m: ''.join(r) for m, r in ramps.items()}); print('edges', {c: glyphs.index(c) for c in EDGES}, 'star', glyphs.index(SPECIAL))
