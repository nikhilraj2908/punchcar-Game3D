"""Original procedural surface maps for the Cyber Colosseum pilot."""
from pathlib import Path
import numpy as np
from PIL import Image
root=Path(__file__).resolve().parents[1]/'assets/pilot/materials'
root.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(3516)
def save(n,a):
 a=np.asarray(np.clip(a*255,0,255),dtype=np.uint8);Image.fromarray(a).save(root/n)
def normal(n,h,strength=1):
 dy,dx=np.gradient(h);v=np.stack([-dx*strength,dy*strength,np.ones_like(h)],-1);v/=np.linalg.norm(v,axis=-1,keepdims=True)
 save(n,v*.5+.5)
N=512;y,x=np.mgrid[:N,:N];u=(x%256)/256;v=(y%256)/256
d=np.minimum(np.minimum(u,1-u),np.minimum(v,1-v));seam=np.clip(d*105,0,1)
noise=rng.normal(0,.028,(N,N));brush=.025*np.sin(y*1.72)+.013*np.sin(y*.47+x*.027)
panel=np.where((x//256+y//256)%2==0,1,.90)
riv=np.zeros((N,N));riv_high=np.zeros((N,N))
for X in [12,243,268,499]:
 for Y in [12,243,268,499]:
  r=np.sqrt((x-X)**2+(y-Y)**2);riv=np.maximum(riv,np.exp(-((r-4)/1.25)**2));riv_high=np.maximum(riv_high,np.clip(1-r/4,0,1))
h=.035*seam+.02*riv_high-.011*riv
base=(.78+noise+brush)*panel*(.33+.67*seam)-.28*riv+.09*riv_high
save('floor_steel_albedo.png',np.stack([base*.70,base*.79,base*.90],-1))
normal('floor_steel_normal.png',h,160)
save('floor_steel_roughness.png',np.clip(.50+noise*.8+(.20*(1-seam))-.12*riv_high,.22,.86))
for name,rough,grain,amp in [('paint',.30,.014,2.2),('metal',.34,.035,3.0),('rubber',.83,.065,4.0),('leather',.49,.039,3.8),('crate',.48,.040,4.5)]:
 N=256;y,x=np.mgrid[:N,:N];fine=rng.normal(0,grain,(N,N));coarse=.4*grain*np.sin(x*.28+y*.12)*np.cos(y*.17-x*.09);h=fine+coarse
 val=np.clip(.89+fine*.72+coarse*.5,.68,1)
 if name in ['metal','paint','crate']: val-=.017*(np.sin(y*1.7)>.95)
 save(name+'_albedo.png',np.stack([val,val,val],-1));normal(name+'_normal.png',h,amp)
 save(name+'_roughness.png',np.clip(rough+fine*.42+coarse,.07,.98))
N=256;y,x=np.mgrid[:N,:N];d=((x-127.5)/126)**2+((y-127.5)/126)**2
a=np.exp(-d*3.8)*np.clip((1-d)*3,0,1)*.60
save('contact_shadow.png',np.stack([np.zeros_like(a),np.zeros_like(a),np.zeros_like(a),a],-1))
