"""Original seamless PBR maps for all five arena themes. Pillow + NumPy."""
from pathlib import Path
from PIL import Image
import numpy as np
out=Path(__file__).resolve().parents[1]/'assets/arena_upgrade/materials';out.mkdir(parents=True,exist_ok=True)
N=512;y,x=np.mgrid[:N,:N];u=x/N;v=y/N
rng=np.random.default_rng(8921)
def noise(freq):
    q=rng.normal(0,1,(freq,freq))
    yy=v*freq;xx=u*freq;j=yy.astype(int);i=xx.astype(int);a=xx-i;b=yy-j;a=a*a*(3-2*a);b=b*b*(3-2*b)
    return ((q[j,i]*(1-a)+q[j,(i+1)%freq]*a)*(1-b)+(q[(j+1)%freq,i]*(1-a)+q[(j+1)%freq,(i+1)%freq]*a)*b)
def save(name,a):Image.fromarray(np.uint8(np.clip(a*255,0,255))).save(out/name,optimize=True)
def gen(name,base,kind,rough):
    broad=noise(8)*.5+noise(17)*.24; medium=noise(45)*.20;grain=rng.normal(0,.035,(N,N))
    q=broad+medium;h=q*.1+grain*.36;seam=np.ones((N,N));color=1+q*.16+grain*.8
    if kind=='asphalt':
        h=medium*.16+grain*.9+broad*.025
        color=1+q*.17+grain*1.5
        # faint old tyre rubber, aggregate and patched sections, never strong gameplay markings
        color-=.12*np.exp(-((np.sin(2*np.pi*u)*.70+np.sin(2*np.pi*v)*.15)/.07)**2)*(np.sin(2*np.pi*v)**2)
    if kind=='ice':
        # warped crystal fracture network, low amplitude for clear driving
        a=np.abs(np.sin(2*np.pi*(u*3+v*2)+broad*1.4));b=np.abs(np.sin(2*np.pi*(u*2-v*3)+q*1.2))
        vein=np.exp(-np.minimum(a,b)*18)
        color=1+.14*broad+.12*vein;h=.08*broad+.045*vein+grain*.15
    if kind=='basalt':
        a=np.abs(np.sin(2*np.pi*(u*4+v)+q*1.3));b=np.abs(np.sin(2*np.pi*(v*4-u)+q*1.1))
        seam=np.clip(np.minimum(a,b)*5,0,1)
        color=(1+q*.25+grain*.55)*(.80+.20*seam);h=.12*broad+.10*seam+grain*.35
    if kind in ('deck','concrete'):
        a=np.abs(np.sin(np.pi*4*u));b=np.abs(np.sin(np.pi*4*v))
        seam=np.clip(np.minimum(a,b)*27,0,1)
        color=(1+q*.10+grain*.65)*(.79+.21*seam)
        h=.05*broad+.06*seam+grain*.22
        if kind=='concrete':color=1+q*.17+grain*.95;h=.05*broad+grain*.48
    col=np.array(base)[None,None,:]*color[:,:,None]
    dy=(np.roll(h,-1,0)-np.roll(h,1,0))*.5;dx=(np.roll(h,-1,1)-np.roll(h,1,1))*.5
    normal=np.stack((-dx*2.1,dy*2.1,np.ones_like(h)),axis=-1);normal/=np.linalg.norm(normal,axis=-1,keepdims=True)
    save(name+'_albedo.png',col);save(name+'_normal.png',normal*.5+.5);save(name+'_roughness.png',np.clip(rough+q*.07+grain*.4+(1-seam)*.08,.18,.98))
for item in [('rooftop',(.36,.40,.46),'asphalt',.72),('glacier',(.76,.87,.95),'ice',.39),('volcano',(.37,.32,.31),'basalt',.78),('skydeck',(.63,.69,.74),'deck',.63),('skatepark',(.63,.65,.68),'concrete',.77)]:gen(*item)
