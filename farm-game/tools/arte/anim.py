import sys
import numpy as np
from PIL import Image
from scipy import ndimage
sys.path.insert(0, '.')
from cortar import alpha_fundo

def frames(arq, n, pref, alvo=192, skip_top=False):
    img = Image.open(arq).convert("RGB")
    m = alpha_fundo(img)
    lab, k = ndimage.label(ndimage.binary_dilation(m, iterations=3))
    ar = ndimage.sum(m, lab, range(1, k + 1))
    idx = [i for i in np.argsort(-ar) if ar[i] > ar.max() * 0.3]
    sls = ndimage.find_objects(lab)
    cand = [(sls[i], i + 1) for i in idx]
    if skip_top and len(cand) > n:
        cand.sort(key=lambda c: c[0][0].start)
        cand = cand[1:]
    cand = cand[:n]
    cand.sort(key=lambda c: c[0][1].start)
    crops = []
    for sl, li in cand:
        mk = (lab[sl] == li) & m[sl]
        mk = ndimage.binary_erosion(mk, iterations=1)
        rgba = np.dstack([np.asarray(img)[sl], (mk * 255).astype(np.uint8)])
        crops.append(Image.fromarray(rgba, "RGBA"))
    W = max(c.width for c in crops); H = max(c.height for c in crops)
    k = alvo / max(W, H)
    for j, c in enumerate(crops):
        cv = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        cv.paste(c, ((W - c.width) // 2, H - c.height))
        o = cv.resize((round(W * k), round(H * k)), Image.LANCZOS)
        a = np.asarray(o).copy(); a[:, :, 3] = np.where(a[:, :, 3] > 110, 255, 0)
        Image.fromarray(a).save(f"{pref}_{j}.png", optimize=True)
        print(pref, j, o.size, c.size)

frames(sys.argv[1], int(sys.argv[2]), sys.argv[3], skip_top=len(sys.argv) > 4)
