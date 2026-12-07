# القبضة (صورة الأونر من جيمني) -> assets/boards/demon_fist.webp: قص الأخضر وتلاشي الرسغ.
# python3 tool/fist/make_fist.py
import numpy as np
from PIL import Image, ImageFilter
im=np.asarray(Image.open('tool/fist/demon_fist_src.jpg').convert('RGB')).astype(np.float32)
r,g,b=im[...,0],im[...,1],im[...,2]
sp=g-np.maximum(r,b)
a=np.clip(1-(sp-25)/90,0,1)
# despill: the green that leaks into the smoke and edges
m=np.maximum(r,b)
g2=np.minimum(g,m)
out=np.stack([r,g2,b],-1)
# greenish smoke: make it plain black-grey smoke, partly see-through
gs=np.clip((sp-2)/20,0,1)
grey=(r+g2+b)/3*0.35
out=out*(1-gs[...,None])+grey[...,None]*gs[...,None]
a=a*(1-0.5*gs)
# wrist: fades out to the right (from the wrist bones on)
xx=np.arange(im.shape[1])[None,:]*np.ones((im.shape[0],1))
a=a*np.clip(1-(xx-860)/130,0,1)
A=Image.fromarray((a*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))
rgba=Image.fromarray(out.clip(0,255).astype(np.uint8)).convert('RGBA');rgba.putalpha(A)
# remove specks: alpha < 12 -> 0
arr=np.asarray(rgba).copy();arr[...,3][arr[...,3]<12]=0;rgba=Image.fromarray(arr)
bb=rgba.getbbox();print(bb);rgba=rgba.crop(bb)
rgba.thumbnail((640,640),Image.LANCZOS)
rgba.save('assets/boards/demon_fist.webp',quality=90,method=6)
print(rgba.size)
