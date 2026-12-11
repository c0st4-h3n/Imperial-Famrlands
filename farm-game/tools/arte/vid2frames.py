# uso: python3 vid2frames.py video.mp4 saida_prefixo [N]
import sys, subprocess, os, glob
from PIL import Image, ImageChops
vid, pre = sys.argv[1], sys.argv[2]; N = int(sys.argv[3]) if len(sys.argv)>3 else 12
d = pre + "_raw"; os.makedirs(d, exist_ok=True)
for f in glob.glob(d+"/*.png"): os.remove(f)
subprocess.run(["ffmpeg","-loglevel","error","-i",vid,d+"/%04d.png"],check=True)
fs = sorted(glob.glob(d+"/*.png"))
def key(p):
    im = Image.open(p).convert("RGB"); r,g,b = im.split()
    if os.environ.get("KEYD"):
        import numpy as np
        a=np.asarray(im).astype(int); d2=((a-[0,175,64])**2).sum(-1)
        m=Image.fromarray(np.where(d2<int(os.environ["KEYD"])**2,0,255).astype("uint8"))
    else:
        m = Image.eval(ImageChops.subtract(g, ImageChops.lighter(r,b)), lambda v: 0 if v>45 else 255)
    im = im.convert("RGBA"); im.putalpha(m); return im
ims = [key(p) for p in fs]
# assinatura das pernas: máscara reduzida da metade de baixo
def sig(im):
    a = im.getchannel("A"); w,h = a.size; bb = a.getbbox()
    return a.crop((0,int(h*0.55),w,h)).resize((64,24))
S = [sig(i) for i in ims]
def dist(a,b): return sum(ImageChops.difference(a,b).histogram()[i]*i for i in range(256))
# procura o período: a partir de 6 quadros, o menor erro de repetição médio
n = len(ims); best=None
for P in range(8, min(40, n//2)):
    e = sum(dist(S[i],S[i+P]) for i in range(0, n-P, 2)) / len(range(0,n-P,2))
    if best is None or e < best[1]: best=(P,e)
P = int(os.environ.get("P", best[0])); ini = int(os.environ.get("INI", n//4))
print("quadros", n, "periodo", P)
sel = [ims[ini + round(k*P/N)] for k in range(N)]
# recorte comum
bb = [s.getchannel("A").getbbox() for s in sel]
u = (min(b[0] for b in bb),min(b[1] for b in bb),max(b[2] for b in bb),max(b[3] for b in bb))
for k,s in enumerate(sel): s.crop(u).save(f"{pre}_{k}.png")
