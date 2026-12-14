"""Generate periodic material maps for the shop. No external images."""
import numpy as np
from PIL import Image
from pathlib import Path
out=Path('assets/materials')
rng=np.random.default_rng(907)
def noise(a,b):
    v=rng.normal(size=(b,a)).astype('f')
    pad=np.pad(v,3,mode='wrap')
    sx,sy=n//a,n//b
    return np.asarray(Image.fromarray(pad).resize((n+6*sx,n+6*sy),Image.Resampling.BICUBIC))[3*sy:3*sy+n,3*sx:3*sx+n]
def save(name,base,shade,r,h):
    def write(suffix,m):
        Image.fromarray(np.uint8(np.clip(m,0,255))).save(out/(name+suffix+'.jpg'),quality=91)
    write('',np.array(base)+shade[:,:,None])
    write('_r',r)
    v=np.stack([(np.roll(h,1,1)-np.roll(h,-1,1)),(np.roll(h,-1,0)-np.roll(h,1,0)),np.ones_like(h)],2)
    write('_n',127.5+127.5*v/np.linalg.norm(v,axis=2,keepdims=True))
n=1024
y,x=np.indices((n,n))
p=y+4*noise(4,8)+noise(16,16)
rings=np.sin(p*.49+noise(4,16)*2)
fibers=noise(8,512)*3+noise(32,256)*3+rings*4
broad=noise(4,32)*6+noise(2,8)*4
edge=np.where(y%128<2,1.,0.)
save('ash',[153,95,50],fibers+broad-32*edge,112+fibers*2+broad,.006*fibers-.105*edge)
n=512
dust=noise(n,n)
blot=noise(8,8)+noise(32,32)*.6
scratch=noise(8,512)
save('zinc',[177,183,187],dust*3+scratch*3+blot*2,131+scratch*12+blot*7,.013*scratch+.01*dust)
save('wash',[103,109,82],blot*4+3*dust+np.maximum(0,blot-1.6)*17,210+dust*5,.017*dust+.035*blot)
save('cement',[146,148,146],blot*5+5*dust,159+blot*12+9*dust,.015*dust)
