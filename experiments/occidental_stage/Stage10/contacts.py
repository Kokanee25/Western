"""Offline triangle overlap checks and wrist clearance curves, in metres."""
from pathlib import Path
import sys, json, struct, os
import bpy
from mathutils.bvhtree import BVHTree
import numpy as np

root=Path(__file__).parent
mode=sys.argv[1]
bake=mode=='before'
stream=open(root/'work'/f'{mode}.bin','rb')
def read(dtype=np.float32):
    n=struct.unpack('<I',stream.read(4))[0]
    return np.frombuffer(stream.read(n),dtype).reshape(-1,3)
def tree(x,f):
    return BVHTree.FromPolygons(x.tolist(), f.tolist(),all_triangles=True)
def compact(f):
    ids,r=np.unique(f,return_inverse=True)
    return ids,r.reshape(-1,3)
hands=[compact(read(np.int32)) for _ in range(2)]
cloth=read(np.int32)
cord=read(np.int32)
cord=np.vstack([cord+i*126 for i in range(5)])
# Same 20 radial divisions and 10 latitude rings as the fasteners.
theta=np.arange(20)*np.pi/10
phi=np.linspace(0,np.pi,12)[:,None]
unit=np.stack([np.sin(phi)*np.cos(theta),np.cos(phi)+theta*0,np.sin(phi)*np.sin(theta)],axis=-1).reshape(-1,3)
faces=np.array([[j*20+k,j*20+(k+1)%20,(j+1)*20+k] for j in range(11) for k in range(20)])
faces=np.vstack([faces, np.column_stack([faces[:,1],faces[:,1]+20,faces[:,2]])])
faces=np.vstack([faces+i*len(unit) for i in range(10)])
spheres=np.vstack([unit*r for r in [.0115,.0095]*5])
stats=[]; track=[]; contacts=[]
for tick in range(301):
    pts=[read()[ids] for ids,f in hands]
    x=read(); y=read(); p=read()
    z=spheres+np.repeat(p,len(unit),axis=0)
    bodies=[tree(a,f) for a,(_,f) in zip(pts,hands)]
    row=[tick,len(bodies[0].overlap(bodies[1]))]
    if tick in [72,112,161,199,244]:
        j=[72,112,161,199,244].index(tick)
        distance=bodies[0].find_nearest(p[j*2+1])[3]-.0095
        left=min(bodies[1].find_nearest(point)[3] for point in y[j*126:(j+1)*126])
        right=min(bodies[0].find_nearest(point)[3] for point in y[j*126:(j+1)*126])
        print('tick',tick,'skin to cap mm',round(distance*1000,2),'left to cord mm',round(left*1000,2))
        contacts.append([tick,distance,left,right])
    delta=[]
    for side,(a,(_,f)) in enumerate(zip(pts,hands)):
        lo=a.min(0)-.002; hi=a.max(0)+.002
        lo[2]-=.108
        parts=[]
        for v,idx in [(x,cloth),(y,cord),(z,faces)]:
            inside=((v>lo)&(v<hi)).all(axis=1)
            fl=idx[inside[idx].any(axis=1)]
            if len(fl):
                ids,ix=compact(fl)
                parts.append(tree(v[ids],ix))
                row.append(len(bodies[side].overlap(parts[-1])))
            else: row.append(0)
        move=0.
        if bake and any(row[-3:]):
            # Find the first safe offset by stepping away from the chest.
            def hit(d):
                b=tree(a-[0,0,d],f)
                return any(b.overlap(other) for other in parts)
            move=.006
            while move<.15 and hit(move):move+=.006
            for step in [.003,.0015,.00075]:
                if not hit(move-step):move-=step
            move+=.002
        delta.append(move)
    track.append(delta)
    stats.append(row)
    if tick%60==0:print(tick,row,delta,flush=True)
stats=np.array(stats)
print('intersecting ticks: hand/hand, R cloth cord pearl, L cloth cord pearl',np.sum(stats[:,1:]>0,axis=0))
print('peak pairs',stats[:,1:].max(axis=0))
print('hit rows',stats[np.any(stats[:,1:]>0,axis=1)][:16].tolist())
np.savetxt(root/f'{mode}-grip.csv',contacts,delimiter=',',fmt='%.6f',header='tick,right_to_pearl_m,left_to_loop_m,right_to_loop_m',comments='')
np.savetxt(root/f'{mode}.csv',stats,fmt='%d',delimiter=',',header='tick,hand_hand,r_fabric,r_cord,r_pearl,l_fabric,l_cord,l_pearl',comments='')
if bake:
    # A rounded upper envelope anticipates contact and lets go gradually.
    track=np.asarray(track)
    indices=np.arange(len(track))
    env=np.max(track[:,None,:]-.00043*((indices[None,:]-indices[:,None])**2)[:,:,None],axis=0)
    curve=np.stack([np.convolve(v,[.0625,.25,.375,.25,.0625],mode='same') for v in env.T],axis=1)
    curve=np.maximum(curve,track)
    print('peak mm',curve.max(axis=0)*1000,'peak frames',curve.argmax(axis=0),'button offsets',curve[[72,112,161,199,244]]*1000)
    (root/'clearance.json').write_text(json.dumps(curve.round(6).tolist()))
sys.stdout.flush()
os._exit(1 if not bake and stats[:,1:].any() else 0)
