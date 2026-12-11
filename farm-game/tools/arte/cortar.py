"""Recorta sprites de folhas geradas por IA (fundo branco) em PNGs com transparência.

uso:
  cortar.py linha  <folha.png> <n> <saida_prefixo>   # n figuras numa linha (heróis)
  cortar.py grade  <folha.png> <cols> <rows> <saida_prefixo>  # grade (bichos/itens)
  cortar.py chao   <folha.png> <saida.png>           # textura de chão emendável

Passos: fundo branco -> transparente (flood fill a partir das bordas, com
tolerância), componentes conectados, junta pedaços próximos, ordena, corta com
margem, detecta o tamanho do "pixel" da arte e reduz para a grade real de
pixels (nearest), quantiza a paleta. Saída pequena, nítida, para filtro NEAREST.
"""
import sys
from collections import deque

import numpy as np
from PIL import Image

TOL = 34  # distância ao branco que ainda conta como fundo


def alpha_fundo(img: Image.Image) -> np.ndarray:
    a = np.asarray(img.convert("RGB")).astype(np.int16)
    h, w, _ = a.shape
    dist = np.abs(255 - a).max(axis=2)
    perto = dist <= TOL
    fundo = np.zeros((h, w), bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if perto[y, x] and not fundo[y, x]:
                fundo[y, x] = True
                q.append((y, x))
    for y in range(h):
        for x in (0, w - 1):
            if perto[y, x] and not fundo[y, x]:
                fundo[y, x] = True
                q.append((y, x))
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and perto[ny, nx] and not fundo[ny, nx]:
                fundo[ny, nx] = True
                q.append((ny, nx))
    return ~fundo


def componentes(mask: np.ndarray, juntar: int):
    from scipy import ndimage
    dil = ndimage.binary_dilation(mask, iterations=juntar)
    lab, n = ndimage.label(dil)
    objs = ndimage.find_objects(lab)
    out = []
    for i, sl in enumerate(objs):
        sub = (lab[sl] == i + 1) & mask[sl]
        area = int(sub.sum())
        out.append((sl, area))
    return out


def tamanho_pixel(rgb: np.ndarray, mask: np.ndarray) -> int:
    """Estima o lado do 'pixel' da arte pelas fronteiras de cor horizontais."""
    best, best_s = 1, -1.0
    g = rgb.astype(np.int16)
    dif = (np.abs(np.diff(g, axis=1)).sum(axis=2) > 40) & mask[:, 1:]
    cols = dif.sum(axis=0)
    if cols.sum() == 0:
        return 1
    for p in range(3, 17):
        s = 0.0
        for off in range(p):
            s = max(s, cols[off::p].sum() / max(1, cols.sum()) * p)
        if s > best_s + 0.08:
            best, best_s = p, s
    return best


def reduzir(img: Image.Image, mask: np.ndarray, p: int, cores: int = 48) -> Image.Image:
    rgba = np.dstack([np.asarray(img.convert("RGB")), (mask * 255).astype(np.uint8)])
    im = Image.fromarray(rgba, "RGBA")
    w, h = im.size
    small = im.resize((max(1, round(w / p)), max(1, round(h / p))), Image.NEAREST)
    a = np.asarray(small)
    alpha = a[:, :, 3] > 127
    rgb = Image.fromarray(a[:, :, :3]).quantize(cores, method=Image.Quantize.MEDIANCUT).convert("RGB")
    out = np.dstack([np.asarray(rgb), (alpha * 255).astype(np.uint8)])
    return Image.fromarray(out, "RGBA")


def encolher(im, m, alvo):
    from scipy import ndimage
    m = ndimage.binary_erosion(m, iterations=2)
    rgba = np.dstack([np.asarray(im), (m * 255).astype(np.uint8)])
    o = Image.fromarray(rgba, "RGBA")
    k = alvo / max(o.size)
    if k < 1:
        o = o.resize((max(1, round(o.size[0] * k)), max(1, round(o.size[1] * k))), Image.LANCZOS)
    a = np.asarray(o).copy()
    a[:, :, 3] = np.where(a[:, :, 3] > 110, 255, 0)
    return Image.fromarray(a, "RGBA")


def recorte(img, mask, sl, pad=4):
    y0, y1 = max(0, sl[0].start - pad), min(mask.shape[0], sl[0].stop + pad)
    x0, x1 = max(0, sl[1].start - pad), min(mask.shape[1], sl[1].stop + pad)
    return img.crop((x0, y0, x1, y1)), mask[y0:y1, x0:x1]


def salvar(img, mask, nome, p):
    out = reduzir(img, mask, p)
    out.save(nome, optimize=True)
    return out.size


def _maior(sub):
    from scipy import ndimage
    lab, n = ndimage.label(ndimage.binary_dilation(sub, iterations=4))
    if n == 0:
        return None
    areas = ndimage.sum(sub, lab, range(1, n + 1))
    return np.isin(lab, [i + 1 for i, a in enumerate(areas) if a > areas.max() * 0.15]) & sub


def linha(arq, n, pref, alvo=256):
    img = Image.open(arq).convert("RGB")
    mask = alpha_fundo(img)
    w = mask.shape[1]
    col = mask.sum(axis=0).astype(float)
    xs = np.where(col > 0)[0]
    x0, x1 = xs.min(), xs.max()
    cuts = [x0]
    for k in range(1, n):
        c = x0 + (x1 - x0) * k / n
        r = int((x1 - x0) / n / 3)
        win = col[int(c - r):int(c + r)]
        cuts.append(int(c - r) + int(np.argmin(win)))
    cuts.append(x1 + 1)
    vazios = [col[cuts[k]] for k in range(1, n)]
    for i in range(n):
        sub = np.zeros_like(mask)
        sub[:, cuts[i]:cuts[i + 1]] = mask[:, cuts[i]:cuts[i + 1]]
        keep = _maior(sub)
        ys, xs2 = np.where(keep)
        sl = (slice(ys.min(), ys.max() + 1), slice(xs2.min(), xs2.max() + 1))
        im, m = recorte(img, keep, sl)
        out = encolher(im, m, alvo)
        out.save(pref + f"_{i}.png", optimize=True)
        print(pref + f"_{i}.png", out.size, "corte", int(vazios[i - 1]) if i else 0)


def grade(arq, cols, rows, pref, alvo=192):
    img = Image.open(arq).convert("RGB")
    mask = alpha_fundo(img)
    w, h = img.size
    p = tamanho_pixel(np.asarray(img), mask)
    from scipy import ndimage
    k = 0
    for r in range(rows):
        for c in range(cols):
            x0, x1 = int(c * w / cols), int((c + 1) * w / cols)
            y0, y1 = int(r * h / rows), int((r + 1) * h / rows)
            sub = mask[y0:y1, x0:x1]
            lab, n = ndimage.label(ndimage.binary_dilation(sub, iterations=5))
            if n == 0:
                print("vazio", r, c); k += 1; continue
            areas = ndimage.sum(sub, lab, range(1, n + 1))
            keep = np.isin(lab, [i + 1 for i, a in enumerate(areas) if a > areas.max() * 0.12]) & sub
            ys, xs = np.where(keep)
            sl = (slice(ys.min() + y0, ys.max() + y0 + 1), slice(xs.min() + x0, xs.max() + x0 + 1))
            full = np.zeros_like(mask); full[y0:y1, x0:x1] = keep
            im, m = recorte(img, full, sl)
            out = encolher(im, m, alvo)
            out.save(pref + f"_{k}.png", optimize=True)
            print(pref + f"_{k}.png", out.size)
            k += 1


def chao(arq, saida):
    img = Image.open(arq).convert("RGB")
    a = np.asarray(img)
    # corta bordas brancas/margens
    nb = np.abs(255 - a.astype(np.int16)).max(axis=2) > 40
    ys, xs = np.where(nb)
    pad = 12
    img = img.crop((xs.min() + pad, ys.min() + pad, xs.max() - pad, ys.max() - pad))
    s = min(img.size)
    img = img.crop((0, 0, s, s))
    img = img.resize((256, 256), Image.LANCZOS)
    # emenda: mistura com a versão deslocada meia volta nas bordas
    a = np.asarray(img).astype(np.float32)
    n = a.shape[0]
    sh = np.roll(np.roll(a, n // 2, 0), n // 2, 1)
    yy, xx = np.mgrid[0:n, 0:n]
    d = np.minimum(np.minimum(yy, n - 1 - yy), np.minimum(xx, n - 1 - xx)) / (n * 0.25)
    wgt = np.clip(d, 0, 1)[..., None]
    out = a * wgt + sh * (1 - wgt)
    Image.fromarray(out.astype(np.uint8)).quantize(40).convert("RGB").save(saida, optimize=True)
    print(saida, n)


if __name__ == "__main__":
    cmd = sys.argv[1]
    if cmd == "linha":
        linha(sys.argv[2], int(sys.argv[3]), sys.argv[4])
    elif cmd == "grade":
        grade(sys.argv[2], int(sys.argv[3]), int(sys.argv[4]), sys.argv[5])
    elif cmd == "chao":
        chao(sys.argv[2], sys.argv[3])
