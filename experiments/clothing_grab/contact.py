"""Discrete vertex check for the unmodified Godot geometry. Never a continuous collision proof."""
import struct
import numpy as np
from pathlib import Path
from scipy.spatial import cKDTree
def contact(frame):
    with open(f'out/{frame:04d}.dat','rb') as f:
        v=[]
        for j in range(struct.unpack('<I',f.read(4))[0]):
            mat,n,k=struct.unpack('<III',f.read(12))
            pts=np.frombuffer(f.read(n*12),'<f4').reshape((-1,3))
            idx=np.frombuffer(f.read(k*4),'<i4').reshape((-1,3))
            if j==0:
                cloth=pts[idx]
            if mat==2:v.append(pts)
    q=np.vstack(v)
    nearest=cKDTree(cloth.mean(axis=1)[:,:2]).query(q[:,:2],k=24)[1]
    a,b,c=cloth[nearest].transpose((2,0,1,3))
    u=b-a
    w=c-a
    r=q[:,None,:]-a
    def det(x,y):return x[:,:,0]*y[:,:,1]-x[:,:,1]*y[:,:,0]
    denom=det(u,w)
    s=det(r,w)/denom
    t=det(u,r)/denom
    inside=(s>=0)&(t>=0)&(s+t<=1)
    gap=(r[:,:,2]-u[:,:,2]*s-w[:,:,2]*t)*1000
    return float(np.where(inside,gap,np.inf).min()),int(((gap<0)&inside).any(axis=1).sum())
if __name__=='__main__':
    res=[(i,*contact(i)) for i in range(18,115)]
    print('worst frame, z gap mm, vertices below',min(res,key=lambda row:row[1]))
    print('sampled frames with crossing',sum(n>0 for _,_,n in res),'of',len(res))
    print('held',min((r for r in res if 40<=r[0]<=104),key=lambda row:row[1]))
