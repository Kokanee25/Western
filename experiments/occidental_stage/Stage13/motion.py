"""Godot CPU reference for Stage 11. Coordinates use metres and Y up."""
import numpy as np
import struct,sys
from pathlib import Path
BASE=Path(__file__).resolve().parent
def read(n,dtype='<f4'):
    size=struct.unpack('<I',file.read(4))[0]
    return np.frombuffer(file.read(size),dtype=dtype).reshape(-1,n)
source='midpoint.bin' if 'midpoint' in sys.argv[1:] else 'poses.bin'
with (BASE/'work'/source).open('rb') as file:
    groups=[(read(3),read(3,'<i4'),read(2)) for i in range(3)]
    body=[]
    for k in range(3):
        points=read(3)
        indices=read(3,'<i4')
        bones=read(1,'<i4').reshape(len(points),-1)
        weights=read(1).reshape(len(points),-1)
        body.append((points,indices,bones,weights))
    frames=[(read(3).reshape(5,4,3), read(3),*[read(3).reshape(-1,4,3) for _ in range(3)]) for k in range(211)]
    assert not file.read()
def skin(k,i,ids):
    p,_,b,w=body[k]
    m=frames[i][2+k][b[ids]]
    return np.einsum('nk,nkjd,nj->nd',w[ids],m,np.column_stack((p[ids],np.ones(len(ids),np.float32))))
def norm(x):return np.sqrt((x*x).sum(axis=-1,keepdims=True))
def unit(x):return x/np.maximum(norm(x),1e-8)
def dot(x,y):return (x*y).sum(axis=-1,keepdims=True)
def clamp(u):return np.clip(u,0.,1.)
def f(a,b,t):
    u=clamp((t-a)/(b-a))
    return u*u*(3.-2.*u)
def mix(a,b,w):return a+(b-a)*w
def xyz(x,y,z):return np.concatenate(np.broadcast_arrays(x,y,z),axis=-1)
def line(S,E,W,H,u):
    return np.where(u<.43,mix(S,E,u/.43),np.where(u<.85,mix(E,W,(u-.43)/.42),mix(W,H,(u-.85)/.15)))
v=np.vstack([g[0] for g in groups])
tri=np.vstack([g[1]+sum(len(t[0]) for t in groups[:j]) for j,g in enumerate(groups)])
arm,lower=np.hsplit(np.vstack([g[2] for g in groups]),2)
x,y,z=np.hsplit(v,3)
a=np.abs(x)
side=np.where(x>0,np.float32(1.),np.float32(-1.))
right=x>0.
high=f(.89,1.48,y)
front=f(.025,.197,-z)
u=clamp((1.408-y)/.59)
xside=f(.055,.224,a)
lapel=(1.-xside)*front
flank=np.maximum(front,f(.018,.198,a))
wrap=side*np.maximum(front,f(0.,.166,a))
lengthwise=mix(.39+.45*(1.-high)-.42*x+.071*np.sin(z*10.),np.where(right,.33*(1.-u),.68+.29*u),arm)
grip=right*f(.56,.93,arm)*f(.68,.884,u)
d=clamp(lengthwise)*(1.-grip)
gather=arm*right*f(.22,.69,u)
def paths(i):
    mat,bones,_,_=frames[i]
    t=i/30.
    def move(k):return v@mat[k,:3]+mat[k,3]
    s,e,w,h=[np.where(right,bones[k],bones[k+4]) for k in range(4)]
    pin,tail=bones[-2:]
    upper=np.where(right,move(0),move(2))
    fore=np.where(right,move(1),move(3))
    torso=move(4)
    opening=f(.84,1.91,t)
    drop=f(1.96+.11*side,3.59+.13*side,t)
    slide=np.where(right,f(4.23,5.21,t),f(3.08,4.12,t)).astype('f')
    free=f(3.85,4.42,t)
    swing=f(4.69,5.36,t)
    torso+=xyz(side*opening*front*(.109+.032*high)*(1.-.72*xside),.032*opening*front*high,
        -opening*front*(.032+.028*high)-.013*np.sin(20.*y+t*4.)*lapel*opening)
    bent=mix(upper,fore,lower)
    travel=mix(mix(u*.84,.31+.56*u,drop),.92+.145*u,slide)
    axis=line(s,e,w,h,travel)
    tangent=unit(line(s,e,w,h,travel+.045)-line(s,e,w,h,travel-.045))
    binormal=unit(np.cross(tangent,np.array([0.,0.,-1.],np.float32)))
    radial=(x-side*(.174+.035*u))*binormal+(z-.015)*np.cross(tangent,binormal)
    tube=axis+radial*(1.-.22*slide)+.006*np.sin(u*30.+t*5.)*unit(radial+.001)
    bent=mix(bent,tube,f(.0,.65,drop))
    rear=xyz(wrap*(.048+.139*flank)+.31*x*(1.-front),
        .647+.477*high-.086*(1.-flank)+.043*np.sin(12.*x+1.7*t)+.05*wrap,
        .338+.43*z+.028*np.sin(41.*x+y*5.+t*1.9)+.022*np.sin(27.*x-t*3.)+.035*np.sin(17.*x+8.*y+t*2.))
    rear=mix(rear,mix(e,w,.36+slide*.57)+xyz(.44*(x-side*.19),-.26*(1.-high),z*.48),high*flank*.81)
    back=mix(torso,rear,drop)+xyz(side*(.172*front+.097*xside),0.,.092*(1.-front))*np.sin(np.pi*drop)
    loose=mix(bones[3],pin,f(4.24,4.81,t))+xyz(-.123+.5*(x+.21)+.053*np.sin(4.5*t+u*2.),-.192-.34*u,.064+.43*z)
    bent=mix(bent,loose,(~right)*free)
    back=mix(back,loose+np.array([.06,-.055,.02]),(~right)*free*flank*.76)
    p=mix(back,bent,arm)
    folds=np.sin(47.*x+7.*y)*.019+.009*np.sin(53.*z+14.*y)
    hanging=mix(pin,tail,d)
    hanging[:,0:1]+=.082*np.sin(d*np.pi)*np.sin(5.*t-3.*d)
    hanging+=xyz(.57*x+folds,.033*np.sin(11.*z),.52*z+folds)*f(0.,.26,d)
    roll=f(0.,.084,d)
    hanging+=gather*xyz(x-.205,0.,z-.012)*(.21+.46*roll)
    hanging[:,1:2]-=.034*gather*roll
    grab=f(4.43,4.98,t)
    pull=np.maximum(swing,np.maximum(grip*grab,gather*grab))
    p=mix(p,hanging,pull)
    p[:,1:2]=np.maximum(.018,p[:,1:2]+grip*grab*.006)
    return p.astype('f'),(torso,drop,slide,pull,free,opening,back,bent)
if __name__=='__main__':
    for k,(p,idx,b,w) in enumerate(body):
        print(k,p.shape,idx.shape,b.shape)
    for k in [0,30,60,91,117,150,180]:
        p=paths(k)[0]
        print(k,p.min(axis=0),p.max(axis=0),frames[k][1][1])
    for h in np.arange(.875,1.46,.05):
        section=v[(arm[:,0]>.90)&(x[:,0]>0)&(abs(y[:,0]-h)<.019)]
        if len(section): print(round(h,3),np.round(section.min(axis=0),3),np.round(section.max(axis=0),3))
