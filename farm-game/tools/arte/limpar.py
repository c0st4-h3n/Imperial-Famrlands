"""Limpeza de quadros de animação gerados por IA.

Uso: python3 limpar.py <sprite_ref.png> <saida_prefixo> <quadro1.png> [quadro2.png ...]

Para cada quadro:
  - fundo: usa o alfa se houver; senão remove o branco conectado à borda
  - recorta pelo conteúdo e escala para a MESMA altura do sprite de referência
    (mantém a proporção da pose; a largura varia)
  - trava a paleta: cada pixel vai para a cor mais próxima da paleta do sprite
  - alinha todos num canvas comum, pé (base) no mesmo ponto, centralizado
Saída: <prefixo>_0.png, _1.png ...
"""
import sys
from collections import deque

import os

from PIL import Image

LIMIAR = int(os.environ.get("LIMIAR", "110"))


def tira_fundo(im):
    im = im.convert("RGBA")
    a = im.getchannel("A")
    if a.getextrema()[0] < 200:
        return im
    w, h = im.size
    px = im.load()
    vis = bytearray(w * h)
    q = deque()
    for x in range(w):
        q.append((x, 0)); q.append((x, h - 1))
    for y in range(h):
        q.append((0, y)); q.append((w - 1, y))
    while q:
        x, y = q.popleft()
        if x < 0 or y < 0 or x >= w or y >= h or vis[y * w + x]:
            continue
        r, g, b, _ = px[x, y]
        if r < 232 or g < 232 or b < 232:
            continue
        vis[y * w + x] = 1
        px[x, y] = (0, 0, 0, 0)
        q.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))
    return im


def paleta(ref, n=48):
    rgb = Image.new("RGB", ref.size, (0, 0, 0))
    rgb.paste(ref, mask=ref.getchannel("A"))
    return rgb.quantize(n, method=Image.Quantize.MEDIANCUT)


def trava(im, pal):
    a = im.getchannel("A").point(lambda v: 255 if v > LIMIAR else 0)
    rgb = im.convert("RGB").quantize(palette=pal, dither=Image.Dither.NONE).convert("RGBA")
    rgb.putalpha(a)
    return rgb


def main():
    ref = Image.open(sys.argv[1]).convert("RGBA")
    ref = ref.crop(ref.getbbox())
    pal = paleta(ref)
    out = sys.argv[2]
    brutos = []
    for f in sys.argv[3:]:
        im = tira_fundo(Image.open(f))
        a = im.getchannel("A").point(lambda v: 255 if v > LIMIAR else 0)
        im.putalpha(a)
        brutos.append(im.crop(a.getbbox()))
    # uma escala só para todos: a área opaca mediana dos quadros vira a área
    # opaca do sprite (pose deitada ou esticada não fica gigante nem minúscula)
    def area(im):
        return sum(im.getchannel("A").histogram()[LIMIAR + 1:])
    ars = sorted(area(b) for b in brutos)
    k = (area(ref) / ars[len(ars) // 2]) ** 0.5
    quadros = []
    for im in brutos:
        im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
        quadros.append(trava(im, pal))
    cw = max(q.width for q in quadros) + 4
    ch = max(q.height for q in quadros) + 4
    for i, q in enumerate(quadros):
        c = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
        c.alpha_composite(q, ((cw - q.width) // 2, ch - 2 - q.height))
        c.save("%s_%d.png" % (out, i))
    print(out, len(quadros), (cw, ch))


if __name__ == "__main__":
    main()
