"""Removal fit built from the posed T1 geometry. Generates one stream for all three parts."""
from motion import *
import csv,sys,time

# Weld UV splits while relaxing the wool shell. Store the other two parts
# separately so horn buttons never become constraints on the jacket back.
shell_start=len(groups[0][0])+len(groups[1][0])
_,unique,remap=np.unique(np.round(v[shell_start:],5),axis=0,return_index=True,return_inverse=True)
remap=remap.reshape(-1)
use=unique+shell_start
edges=remap[groups[2][1]][:,[0,1,1,2,2,0]].reshape(-1,2)
edges=np.unique(np.sort(edges,axis=1),axis=0)
A,B=edges.T
length=norm(v[use[A]]-v[use[B]])
degree=np.bincount(edges.ravel(),minlength=len(use)).clip(1)[:,None]
def sum3(ids,values,n):
    return np.column_stack([np.bincount(ids,weights=values[:,j],minlength=n) for j in range(3)])
def relax(p,amount):
    pts=p[use].copy()
    for repeat in range(5):
        l=pts[B]-pts[A]
        mag=norm(l)
        # Controlled ease on the inside of a bend, resistance to pulling
        # a row of stitches several times its original length.
        corr=unit(l)*(np.maximum(mag-length*1.14,0.)+np.minimum(mag-length*.73,0.)*.35)
        pts+=(sum3(A,corr,len(pts))-sum3(B,corr,len(pts)))/degree*.82
    p[shell_start:]=mix(p[shell_start:],pts[remap],amount)
def rotate(v,b,c):
    # Shortest transport between consecutive shaft directions.
    r=np.cross(b,c)
    k=np.cross(r,v)
    return v+k+np.cross(r,k)/np.maximum(1.+dot(b,c),.0001)
def guide(i):
    p,(torso,drop,slide,pull,free,opening,back,bent)=paths(i)
    t=i/30.
    bones=frames[i][1]
    tip=bones[3]; pin=bones[8]
    # The soft fold is tied to the cut, with compression from the elbow
    # bend and the measured distance the sleeve has climbed.
    for j,sign in [(0,1.),(4,-1.)]:
        S,E,W,H=bones[j:j+4]
        mark=np.where(((side*sign>0)&(arm>.035))[:,0])[0]
        U=u[mark]; D=drop[mark]; L=slide[mark]
        above=unit(E-S); below=unit(W-E)
        bend=clamp((1.-dot(above,below))*.84)
        inside=unit(below-above)
        travel=mix(mix(.84*U,.31+.56*U,D),.92+.145*U,L)
        # Use parallel transport through the bend instead of resetting
        # the frame to the world axis as the wrist turns.
        axis=line(S,E,W,H,travel)
        tangent=unit(line(S,E,W,H,travel+.09)-line(S,E,W,H,travel-.09))
        ref=np.array([0.,-1.,0.],np.float32)
        basis=rotate(np.array([1.,0.,0.],np.float32),ref,above)
        basis=rotate(basis,above,tangent)
        front_axis=np.cross(tangent,basis)
        rx=x[mark]-sign*(.184+.020*U)
        rz=z[mark]-.007
        phi=np.arctan2(rz,rx)
        radial=unit(rx*basis+rz*front_axis)
        radius=np.clip(np.sqrt(rx*rx+rz*rz),.066,.104)
        concave=f(-.15,.85,dot(radial,inside))
        zone=np.exp(-((travel-.43)/.185)**2)
        pressure=bend*concave*zone
        bunch=f(.04,.82,D)*(1.-f(.51,.98,L))
        phase=U*30.+1.35*np.sin(phi+.45)+.77*np.sin(2.*phi-U*5.)-L*4.2
        ridge=np.sin(phase)+.31*np.sin(2.*phase-.32)
        fold=(.009*pressure+.011*bunch+.003*zone)*ridge
        # More ease over the point of the elbow than in the crook.
        radius+=zone*(.005+.008*bend*(1.-concave))-.012*L
        tube=axis+radial*(radius+fold)+tangent*.009*pressure*np.cos(phase)
        blend=f(.42,.95,arm[mark])*(1.-pull[mark])
        if j==4:blend*=1.-free
        blend*=f(.015,.26,U)*(.92-.38*f(.73,.94,U)*(1.-D))
        p[mark]=mix(p[mark],tube,blend)
    # Bias-cut panels hang lower at their centre as the shoulders release.
    # Let the folds fan out from each armhole and fade into the heavier hem.
    hang=drop*(1.-pull)*(1.-arm)
    center=1.-f(.015,.2,a)
    ph=38.*x+3.*(1.-high)*np.sin(16.*x)+side*high*1.3
    pleat=(np.sin(ph)+.35*np.sin(2.*ph+.2))*(.014+.017*(1.-high))
    # Keep the side seam tucked behind the sleeve, then direct the yoke
    # below the elbows as it comes off the shoulder. The front panels should
    # never take a shortcut through the crook of the arm.
    sideband=f(.069,.21,a)*(1.-f(.035,.175,np.abs(z)))
    p[:,0:1]-=side*.049*sideband*(1.-arm)*(1.-drop)*f(.85,1.02,y)*(1.-f(1.16,1.39,y))
    release=f(.14,.80,drop)*(1.-pull)
    p[:,1:2]-=release*(1.-f(.16,.75,arm))*(.135*high+.021)
    p[:,0:1]-=side*release*(1.-f(.12,.79,arm))*.034
    p[:,1:2]-=hang*(.086*center+.04*(1.-high))
    p[:,2:3]+=hang*(.025+.012*center+pleat)
    p[:,0:1]-=hang*x*.18*(1.-high)
    # Keep some moving volume after the free cuff falls, with material
    # near the hand quieter than the part over the knees.
    p+=pull*f(.03,.52,d)*xyz(.022*np.sin(ph+2.*d),.017*np.sin(23.*x+3.*d),
            .026*np.sin(29.*x+2.2*d+.33*np.sin(6.*t))+.015*np.cos(14.*y+16.*x))
    relax(p,.86)
    return p

# Support planes from the posed triangles around each elbow. The elbow
# proxy is refreshed for every pose rather than measured from the bind.
def fibonacci(n):
    i=np.arange(n)
    v=1.-2.*(i+.5)/n
    theta=i*2.399963229728653
    return np.column_stack([np.sqrt(1.-v*v)*np.cos(theta),v,np.sqrt(1.-v*v)*np.sin(theta)]).astype('f')
planes=fibonacci(90)
def local_skin(k):
    p,idx,_,_=body[k]
    subset=idx[(p[:,1]>.64)[idx].any(axis=1)]
    ids,ix=np.unique(subset,return_inverse=True)
    return ids,ix.reshape(-1,3)
skin_parts=[local_skin(0),local_skin(1)]
def fit(i,p,finish=False):
    joints=frames[i][1]
    if i>166:return
    # Use the actual triangles in both underlayers, including their
    # far corners. Plane projection clears a triangle as a whole.
    layers=[(skin(k,i,ids),ix) for k,(ids,ix) in enumerate(skin_parts)]
    for j in [1,5]:
        E=joints[j]
        points=[]
        for vertices,ix in layers:
            candidate=ix[(norm(vertices-E)[:,0]<.105)[ix].any(1)]
            points.append(vertices[np.unique(candidate)]-E)
        support=np.max(np.vstack(points)@planes.T,axis=0)+.0048
        near=(norm(p-E)[:,0]<.194)
        face=tri[near[tri].any(1)]
        if not len(face):continue
        ids,ix=np.unique(face,return_inverse=True)
        ix=ix.reshape(-1,3)
        pts=p[ids]-E
        # Give each vertex a smooth initial outward direction. Use the
        # arm as the radial origin, so an elbow cannot turn inside out.
        b=unit(joints[j-1]-E)
        c=unit(joints[j+1]-E)
        axis=np.maximum(0.,dot(pts,b))*b+np.maximum(0.,dot(pts,c))*c
        # The side panels always pass inside the arm and then downwards.
        # Without this material-side constraint an inside point can jump
        # across the whole elbow as the closest contact plane changes.
        down=f(1.98,2.97,i/30.)
        panel=(1.-f(.16,.67,arm[ids]))
        normal=xyz(-side[ids]*(1.-.66*down),-.94*down,.12*down)
        n=unit(pts-.80*axis+.121*panel*normal)
        plane=pts@planes.T-support
        k=np.argmax(plane+.039*(n@planes.T),axis=1)
        nearest=planes[k]
        push=np.maximum(0.,-plane[np.arange(len(ids)),k])[:,None]
        pts+=push*unit(n+.68*nearest)
        for repeat in range(16):
            signed=pts@planes.T-support
            # Eliminate faces whose corners already share a separating plane.
            minimum=np.minimum(np.minimum(signed[ix[:,0]],signed[ix[:,1]]),signed[ix[:,2]])
            sel=minimum.max(axis=1)<-.0002
            if not sel.any():break
            faces=ix[sel]
            idx=minimum[sel].argmax(axis=1)
            forces=np.maximum(0.,-signed[faces,idx[:,None]]+.0006)
            shift=(planes[idx,None,:]*forces[:,:,None]).reshape(-1,3)
            active=faces.ravel()
            count=np.bincount(active,weights=(forces.ravel()>0).astype(float),minlength=len(ids))
            pts+=sum3(active,shift,len(pts))/np.maximum(1.,count)[:,None]
        p[ids]=pts+E
if __name__=='__main__':
    start=time.time()
    target=np.memmap(BASE/'wool.bin',dtype='<f4',mode='w+',shape=(211,len(v),3))
    times=range(211) if len(sys.argv)==1 else [int(q) for q in sys.argv[1:]]
    for i in times:
        p=guide(i)
        fit(i,p)
        p[:,1]=np.maximum(.018,p[:,1])
        assert np.isfinite(p).all()
        target[i]=p
        if i%30==0:print('Frame',i,round(time.time()-start,1),flush=True)
    if len(sys.argv)==1:
        # Smooth the contact displacements, then restore any clearance
        # lost at the fast bend or while the elbow emerges.
        copy=np.array(target)
        for i in range(1,163):
            smoothed=np.mean(copy[max(0,i-2):i+3],axis=0)
            delta=smoothed-copy[i]
            w=.47+.53*f(.003,.017,norm(delta))
            p=copy[i]+delta*w
            relax(p,.66)
            fit(i,p,True)
            target[i]=p
    target.flush()
    print('Bake done',round(time.time()-start,1))
