# Arma la corteza y las frondas de palma a partir de las hojas fotografiadas de Poly Haven
from PIL import Image
import numpy as np, sys
from scipy import ndimage
P,T,S=sys.argv[1:4]
Image.open(S).convert('RGB').save(f'{T}/corteza.webp',quality=88)
def pieces(f,minpx):
    im=Image.open(f).convert('RGBA'); a=np.asarray(im)[...,3]>120; lab,n=ndimage.label(a); out=[]
    for i,s in enumerate(ndimage.find_objects(lab)):
        if (lab[s]==i+1).sum()<minpx: continue
        c=np.asarray(im)[s].copy(); c[...,3]=np.where(lab[s]==i+1,c[...,3],0); out.append(Image.fromarray(c))
    return out
def solid(im):
    a=np.asarray(im).astype(float); m=a[...,3]>100; a[~m,:3]=a[m][:,:3].mean(0)*.8; return Image.fromarray(a.astype('uint8'),'RGBA')
fr=sorted(pieces(f'{P}/fern_02.webp',5000),key=lambda p:-p.height)[0]; solid(fr.resize((256,1024),Image.LANCZOS)).save(f'{T}/fronda.webp',quality=92); print(fr.size)
