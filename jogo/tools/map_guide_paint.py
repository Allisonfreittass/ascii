"""Pinta as guias dos mapas a partir das capturas de tools/map_guide.gd.

Uso: python3 jogo/tools/map_guide_paint.py <pasta>

Para cada <regiao>_id.png (+ _cor.png) gera:
  <regiao>_guia.png     a guia nas cores do prompt, na escala do jogo
  <regiao>_chatgpt.png  a guia centrada numa tela que o ChatGPT aceita
                        (1024x1024, 1536x1024 ou 1024x1536), com branco em volta
  <regiao>_recorte.txt  onde a guia está nessa tela (para recortar a pintura)

Cores (as mesmas do prompt):
  azul         água (rio, mar, lagoa, poças grandes)
  verde-escuro mata, árvores
  verde-claro  campo aberto, capim
  marrom       morro / serra (chão alto)
  cinza-claro  pedra no chão, calçamento, praça
  cinza-azulado rocha, penhasco, paredão
  laranja      estrada, madeira (pontes, cais)
  vermelho     construções e muralhas
  carvão       chão queimado (cinzas)
  amarelo-ocre lavoura abandonada
"""
import sys
import os
from PIL import Image, ImageFilter

C = {
    "agua": (74, 128, 196),
    "mata": (34, 92, 46),
    "campo": (150, 196, 110),
    "morro": (140, 98, 58),
    "calcada": (190, 186, 176),
    "rocha": (104, 110, 128),
    "estrada": (232, 150, 60),
    "casa": (200, 50, 44),
    "queimado": (58, 46, 40),
    "lavoura": (214, 188, 96),
    "vazio": (255, 255, 255),
}

def classify(mid, gh, rgb, bb=0):
    if mid in (4, 13, 22):
        return "agua"
    if mid in (10, 21):
        return "mata"
    if mid == 11:
        return "casa"
    if mid == 25:
        return "rocha"
    if mid == 2:
        return "rocha" if gh > 1.5 else "calcada"
    if mid == 3:
        return "estrada"
    if mid == 5:
        r, g, b = rgb
        mx, mn = max(rgb), min(rgb)
        sat = (mx - mn) / (mx + 1)
        if bb == 255:
            return "lavoura"
        if bb / 250.0 > 0.55:
            return "queimado"
        if gh > 2.6:
            return "morro"
        return "campo"
    if mid == 0:
        # nada desenhado: em Porto Velho é a água depois da barricada; no
        # resto, um ladrilho que a foto pegou vazio (herda o vizinho)
        return "agua" if REGION == "porto_velho" else None
    return None  # gente, bichos, objetos: herda o vizinho

REGION = ""

def paint(folder, nm):
    global REGION
    REGION = nm
    ids = Image.open(os.path.join(folder, nm + "_id.png")).convert("RGB")
    col = Image.open(os.path.join(folder, nm + "_cor.png")).convert("RGB")
    w, h = ids.size
    pi, pc = ids.load(), col.load()
    names = list(C.keys())
    idx = Image.new("L", (w, h), 255)
    po = idx.load()
    for y in range(h):
        for x in range(w):
            r, g, bb = pi[x, y]
            k = classify(r // 8, g / 255.0 * 50.0 - 20.0, pc[x, y], bb)
            if k is not None:
                po[x, y] = names.index(k)
    # o que ficou sem classe (gente, objetos) herda o vizinho mais comum
    for _ in range(30):
        src = idx.copy()
        ps = src.load()
        for y in range(h):
            for x in range(w):
                if ps[x, y] != 255:
                    continue
                cnt = {}
                for dy in (-2, 0, 2):
                    for dx in (-2, 0, 2):
                        xx, yy = x + dx, y + dy
                        if 0 <= xx < w and 0 <= yy < h and ps[xx, yy] != 255:
                            cnt[ps[xx, yy]] = cnt.get(ps[xx, yy], 0) + 1
                if cnt:
                    po[x, y] = max(cnt, key=cnt.get)
    idx = idx.point(lambda v: names.index("campo") if v == 255 else v)
    # tira os pontinhos (flores, pedrinhas, tufos): moda num raio de ~1 m
    idx = idx.filter(ImageFilter.ModeFilter(7)).filter(ImageFilter.ModeFilter(5))
    pal = []
    for n in names:
        pal += list(C[n])
    idx.putpalette(pal + [0] * (768 - len(pal)))
    guide = idx.convert("RGB")
    guide.save(os.path.join(folder, nm + "_guia.png"))
    # tela do ChatGPT
    a = w / h
    if a > 1.25:
        cw, ch = 1536, 1024
    elif a < 0.8:
        cw, ch = 1024, 1536
    else:
        cw, ch = 1024, 1024
    s = min((cw - 40) / w, (ch - 40) / h)
    gw, gh2 = int(w * s), int(h * s)
    canvas = Image.new("RGB", (cw, ch), C["vazio"])
    ox, oy = (cw - gw) // 2, (ch - gh2) // 2
    canvas.paste(guide.resize((gw, gh2), Image.NEAREST), (ox, oy))
    canvas.save(os.path.join(folder, nm + "_chatgpt.png"))
    with open(os.path.join(folder, nm + "_recorte.txt"), "w") as f:
        f.write("%d %d %d %d\n" % (ox, oy, gw, gh2))
    print(nm, w, h, "->", cw, ch, (ox, oy, gw, gh2))

if __name__ == "__main__":
    folder = sys.argv[1]
    for fn in sorted(os.listdir(folder)):
        if fn.endswith("_id.png"):
            paint(folder, fn[:-7])
