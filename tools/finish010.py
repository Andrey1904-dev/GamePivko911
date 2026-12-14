"""Generate shallow normal detail in the existing wall and tile scale."""
from PIL import Image
import numpy as np
rng=np.random.default_rng(10)
for name in ['wall','tile']:
    size=512
    h=rng.normal(size=(size,size))*(.045 if name=='wall' else .023)
    if name=='tile':
        h[:3,:]-=.29
        h[:,:3]-=.29
    v=np.stack([np.roll(h,1,1)-np.roll(h,-1,1),np.roll(h,-1,0)-np.roll(h,1,0),np.ones_like(h)],2)
    Image.fromarray(np.uint8(127.5+127.5*v/np.linalg.norm(v,axis=2,keepdims=True))).save('assets/materials/'+name+'_fine.png')
