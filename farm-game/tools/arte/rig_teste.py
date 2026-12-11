import math, sys
from PIL import Image
def bb(im,t=110):
    a=im.getchannel("A").point(lambda v:255 if v>t else 0); return im.crop(a.getbbox())
corpo=bb(Image.open("corpo.png").convert("RGBA"))
perna=Image.open("perna.png").convert("RGBA")
pb=perna.getchannel("A").point(lambda v:255 if v>110 else 0).getbbox()
# só canela+pé: corta abaixo da coxa
H=pb[3]-pb[1]; perna=bb(perna.crop((pb[0],pb[1]+int(H*0.50),pb[2],pb[3])))
cw,ch=corpo.size
s=(ch*0.36)/perna.size[1]; perna=perna.resize((int(perna.size[0]*s),int(perna.size[1]*s)),Image.LANCZOS)
lw,lh=perna.size
N=8; frames=[]
W,Hc=int(cw*1.6),int(ch*1.45)
for i in range(N):
    t=i/N*2*math.pi
    can=Image.new("RGBA",(W,Hc),(0,0,0,0))
    bob=int(abs(math.sin(t))*ch*0.04)  # sobe na passagem
    by=Hc-ch-int(lh*0.80)-int((1-abs(math.cos(t)))*ch*0.035)
    bx=(W-cw)//2
    for k,(hx,ph) in enumerate([(0.36,0),(0.62,math.pi)]):
        ang=-math.cos(t+ph)*32+(-12 if k==0 else 12)
        lift=max(0,math.sin(t+ph))*lh*0.28
        L=perna.rotate(ang,resample=Image.BICUBIC,expand=True,center=(lw//2,0))
        # pivô: topo-centro; com expand, recalcula posição do pivô
        r=math.radians(ang); cx,cy=L.size[0]/2,L.size[1]/2
        px=-(lw/2)*0; # topo-centro relativo ao centro original
        ox,oy=0,-lh/2
        rx=ox*math.cos(r)+oy*math.sin(r); ry=-ox*math.sin(r)+oy*math.cos(r)
        hipx=bx+cw*hx; hipy=by+ch*0.90
        can.alpha_composite(L,(int(hipx-(cx+rx)),int(hipy-(cy+ry)-lift)))
    can.alpha_composite(corpo,(bx,by))
    frames.append(can)
for i,f in enumerate(frames): f.save(f"rig_{i}.png")
bg=[Image.alpha_composite(Image.new("RGBA",f.size,(200,220,200,255)),f).resize((f.size[0]//3,f.size[1]//3)) for f in frames]
bg[0].save("rig.gif",save_all=True,append_images=bg[1:],duration=90,loop=0)
st=Image.new("RGBA",(bg[0].size[0]*N,bg[0].size[1]))
for i,f in enumerate(bg): st.paste(f,(i*f.size[0],0))
st.save("rig_strip.png")
