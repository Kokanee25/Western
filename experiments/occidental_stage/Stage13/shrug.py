"""Stage 13. Guide the sleeve head around the upper arm in material space."""
from motion import *
import time
shape=(211,len(v),3)
base=np.memmap(BASE.parent/'Stage12'/'wool.bin',dtype='<f4',mode='r',shape=shape)
def smooth(data,sigma):
    radius=round(3*sigma)
    w=np.exp(-.5*(np.arange(-radius,radius+1)/sigma)**2)
    padded=np.pad(data,[(radius,radius),(0,0),(0,0)],mode='edge')
    out=np.zeros_like(data)
    for k,weight in enumerate(w/w.sum()):out+=weight*padded[k:k+len(data)]
    return out
def settle():
    # Filter in material space before solving contacts. This keeps the same
    # vertex on the same side of the wool from one frame to the next.
    pts=np.array(base)
    span=pts[58:121]
    blend=.88*f(0,10,np.arange(len(span)))*(1-f(64,77,np.arange(len(span))))
    span[:]=mix(span,smooth(span,2.0),blend[:,None,None])
    for i in range(211):
        p=pts[i]
        joints=frames[i][1]
        for j,sign,peak in [(0,1.,88),(4,-1.,83)]:
            idx=np.flatnonzero((side[:,0]==sign)&(y[:,0]>1.08))
            U,V,W=v[idx].T
            U=U[:,None]*sign;V=V[:,None];W=W[:,None]
            S,E,F=joints[j:j+3]
            # The back yoke leads and the heavier lapel trails. Sweep
            # shoulder fabric around the outside instead of blending
            # across the arm when the closest bone changes.
            phase=i-peak
            amount=f(-32,-15,phase)*(1.-f(3,22,phase))
            if amount==0.:continue
            q=p[idx].copy()
            progress=f(-19.,13.,phase+np.clip(W*19.,-3.,3.))
            theta=1.60*np.sin(np.clip((W-.012)*6.32,-1.56,1.56))
            where=f(-19,1,phase)
            center=mix(S,E,where)
            # Thickness tapers towards the shirt cuff. Advance lengthwise
            # and roll the sleeve over the elbow before letting it collapse.
            # A rounded crown narrows toward the turn. Let both ends of
            # the collar fall away with the weight of their panels.
            ridge=33.*V+14.*U-8.*W+2.3*progress
            r=.116+.019*(1.-f(.105,.215,U))+.006*np.cos(ridge)
            lift=.044-.219*progress+.063*np.sin(np.pi*progress)
            fall=(1.-f(.05,.245,U))*(.019+.045*progress)
            lift-=fall+.064*np.sin(9.*W)**2+.009*np.cos(19.*U+21.*W)
            # Spread the collar horizontally before lowering it. The back
            # centre stays on the spine side of both shoulder joints.
            dest=center+xyz(sign*(r*np.cos(theta)+.011),lift+.82*(V-1.423)+.12*(U-.215),r*np.sin(theta)+.012)
            centreback=f(.008,.139,U)+f(.0,.06,-W)*(1.-f(.008,.139,U))
            dest[:,0:1]*=centreback
            dest[:,2:3]+=.094*(1.-centreback)+.018*np.sin(theta)
            weight=f(1.17,1.38,V)*(1.-f(.138,.205,np.abs(W)))
            q=mix(q,dest,weight*amount)
            # Open the chest before lowering it, keeping the turned lapel
            # forward of the shoulder and the back hanging behind it.
            roll=f(-32,-15,phase)*(1.-f(0,18,phase))*f(1.14,1.39,V)
            q[:,0:1]+=sign*.052*roll*f(.04,.18,U)*(1.-weight)
            q[:,2:3]+=.043*roll*(f(.02,.13,W)-f(.028,.139,-W))*(1.-weight)
            p[idx]=q
    return pts

# Convex supports of all triangles touching the shoulder and elbow areas.
# Include their far corners to account for long and oblique triangles.
def directions(n):
    k=np.arange(n)
    h=1.-2.*(k+.5)/n
    r=np.sqrt(1.-h*h)
    return np.column_stack([r*np.cos(2.39996323*k),h,r*np.sin(2.39996323*k)]).astype('f')
axes=directions(72)
def section(layer):
    p,idx,_,_=body[layer]
    ids,ix=np.unique(idx[(p[:,1]>.60)[idx].any(axis=1)],return_inverse=True)
    return ids,ix.reshape(-1,3)
parts=list(map(section,range(3)))
def solids(i,elbow_only=False):
    rig=frames[i][1]
    layers=[(skin(k,i,ids),ix) for k,(ids,ix) in enumerate(parts)]
    cuts=[]
    for j in (0,4):
        s,e=rig[j:j+2]
        for c,r in [(s,.145),(mix(s,e,.52),.101),(e,.105)]:
            if elbow_only and r!=.105:continue
            if r==.101 and (i<69 or i>104):continue
            if r==.105 and (i<58 or i>108) and i>6:continue
            if i>=114 and r!=.105:continue
            pts=[]
            for points,faces in (layers[2:] if r==.105 and i<=6 and not elbow_only else layers):
                selected=faces[(norm(points-c)[:,0]<r)[faces].any(1)]
                pts.append(points[np.unique(selected)])
            cloud=np.vstack(pts)
            if not len(cloud):continue
            cuts.append((c,r,(cloud-c)@axes.T))
    return [(c,r,dist.max(0)+.004) for c,r,dist in cuts]
def outside(p,volumes,passes=2):
    for repeat in range(passes):
        for c,r,limits in volumes:
            near=norm(p-c)[:,0]<r+.073
            if not near.any():continue
            ids=np.flatnonzero(near)
            offset=p[ids]-c
            d=offset@axes.T-limits
            deepest=d.max(axis=1)
            active=deepest<.006
            if not active.any():continue
            # Blend neighbouring surface normals. Sharp changes of the
            # active support are visible as single-frame creases.
            dist=d[active]
            highest=deepest[active,None]
            w=np.maximum(0,1+(dist-highest)/.025)**2
            normal=unit(w@axes)
            delta=np.maximum(.0,.004-highest)
            p[ids[active]]+=normal*delta
def separate(p,volumes,passes=4):
    for repeat in range(passes):
        hits=0
        for c,r,limits in volumes:
            near=norm(p-c)[:,0]<r+.073
            if not near.any():continue
            local=tri[near[tri].any(axis=1)]
            ids,faces=np.unique(local,return_inverse=True)
            faces=faces.reshape(-1,3)
            dotp=(p[ids]-c)@axes.T-limits
            minval=np.minimum(np.minimum(dotp[faces[:,0]],dotp[faces[:,1]]),dotp[faces[:,2]])
            valid=minval.max(axis=1)<-.0018
            if not valid.any():continue
            hits+=valid.sum()
            choice=minval[valid].argmax(axis=1)
            verts=faces[valid].ravel()
            plane=choice.repeat(3)
            magnitude=np.maximum(0,.0005-dotp[verts,plane])
            delta=axes[plane]*magnitude[:,None]
            divisor=np.maximum(1,np.bincount(verts,weights=(magnitude>0).astype(float),minlength=len(ids)))[:,None]
            move=np.column_stack([np.bincount(verts,weights=x,minlength=len(ids)) for x in delta.T])
            p[ids]+=move/divisor
        if hits==0:break
def stats(data):
    accel=norm(np.diff(data[51:117],n=2,axis=0))[:,:,0]
    print('Change in step, mm',np.round(np.percentile(accel,[95,99,99.9,100])*1000,2))
    for j,row in enumerate(accel):
        if row.max()>.047:print('Peak',j+52,round(row.max()*1000),row.argmax(),v[row.argmax()].round(3))
if __name__=='__main__':
    start=time.time()
    data=settle()
    cages=[solids(i) for i in range(149)]
    for i,vol in enumerate(cages):
        outside(data[i],vol,3)
    for iteration in range(3):
        w=f(49,61,np.arange(149))*(1.-f(100,113,np.arange(149)))
        data[:149]=mix(data[:149],smooth(data[:149],1.36),.67*w[:,None,None])
        for i,vol in enumerate(cages):outside(data[i],vol)
    for i,vol in enumerate(cages):
        separate(data[i],vol)
        if i%30==0: print('frame',i,round(time.time()-start,2),flush=True)
    data.astype('<f4').tofile(BASE/'work/rough.bin')
    stats(data)
    assert np.isfinite(data).all()
    data.astype('<f4').tofile(BASE/'wool.bin')
