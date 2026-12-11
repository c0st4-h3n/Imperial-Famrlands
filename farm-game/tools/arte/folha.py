import sys,glob
from PIL import Image
fs=sorted(glob.glob(sys.argv[1])); C=140
cols=10; m=Image.new('RGB',(C*cols,C*((len(fs)+cols-1)//cols)),(200,220,200))
for i,f in enumerate(fs):
  im=Image.open(f).convert('RGBA'); im.thumbnail((C-4,C-4)); m.paste(im,((i%cols)*C+2,(i//cols)*C+2),im)
m.save(sys.argv[2]); print(len(fs))
