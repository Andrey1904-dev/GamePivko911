from PIL import Image, ImageDraw
import numpy as np, random, math
random.seed(43)
rng=np.random.default_rng(42)
def noise(x,y):
    return np.array(Image.fromarray(rng.normal(size=(y,x)).astype('f')).resize((1024,1024),Image.Resampling.BICUBIC))
for name,c in [('oak',[145,94,58]),('tile',[164,154,136]),('wall',[208,191,160])]:
    h=noise(9,9)*5+noise(90,90)*3+noise(1024,1024)*5
    if name=='oak':
        y,x=np.indices(h.shape)
        h+=noise(6,270)*11+noise(8,50)*13+np.sin(.5*y+noise(5,14)*3)*6
        h[np.arange(0,1024,128)]-=54
    elif name=='tile':
        h[:5]-=60
        h[:,:5]-=60
        h[5:8]+=18
        h[:,5:8]+=18
    Image.fromarray(np.clip(h[:,:,None]+c,0,255).astype('uint8')).save('assets/materials/'+name+'.jpg',quality=94)
im=Image.new('RGB',(1024,1024),'#c39465')
d=ImageDraw.Draw(im)
for i in range(650):
    x=random.randrange(1024);y=random.randrange(1024)
    r=random.randrange(6,23)
    d.ellipse((x-r,y-r,x+r,y+r),fill='#925634')
    for a in range(random.randint(3,6)):
        u=x+r*math.cos(a*1.3);v=y+.8*r*math.sin(a*1.3)
        d.ellipse((u-9,v-8,u+10,v+7),fill='#321d18')
im.save('assets/materials/leo.png')
