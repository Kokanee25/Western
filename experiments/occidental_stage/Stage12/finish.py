"""Ease the shoulder cap, shape the hanging skirt and damp the sliding folds."""
from wool import *
import shutil
source=BASE/'work'/'drape.bin'
if not source.exists():shutil.copyfile(BASE/'wool.bin',source)
initial=np.memmap(source,dtype='<f4',mode='r',shape=(211,len(v),3))
output=np.memmap(BASE/'wool.bin',dtype='<f4',mode='r+',shape=initial.shape)
result=np.array(initial)
def detail(i,p):
    t=i/30.
    bones=frames[i][1]
    # Lift the top of the sleeve over the moving cotton shoulder seam.
    for idx,sgn in [(0,1.),(4,-1.)]:
        s,e,w=bones[idx:idx+3]
        norm_arm=unit(e-s)
        along=dot(p-s,norm_arm)
        radial=p-s-norm_arm*along
        cap=f(.1,.228,a)*(1.-f(.13,.165,along))*f(-.095,.023,along)
        cap*=(side==sgn)*f(1.20,1.345,y)*(1.-f(2.1,2.61,t))
        cap*=1.-f(.15,.23,norm(radial))
        # Preserve cap volume along the front and outer face of the arm.
        p+=cap*(.012+.009*f(.23,.76,t))*(unit(radial)+np.array([sgn*.29,.125,-.23]))
        # A quilted line along the outside reads as a ridge in the dark wool.
        dist=dot(p-e,unit(w-e))
        outward=unit(p-e-dist*unit(w-e))
        sleeve=arm*(side==sgn)*f(.035,.105,dist)*(1.-f(.18,.254,dist))
        sleeve*=f(.055,.10,norm(p-e))*(1.-f(.19,.29,norm(p-e)))
        wave=np.sin(43.*y+10.*x+17.*z+.42*np.sin(4.*t))
        p+=outward*wave*.006*sleeve*(1.-f(3.27,3.82,t))
    # Let the front corners follow gravity rather than holding a rectangle.
    # Bends travel diagonally from the armholes, lagging at the free hem.
    drop=f(1.98,3.09,t)*(1.-f(4.21,5.14,t))
    hem=(1.-high)*(1.-arm)
    phase=28.*x+8.*z+4.*y+.47*np.sin(1.6*t-6.*y)
    flute=np.sin(phase)+.26*np.sin(2.*phase+.4)
    fan=front*(1.-f(.054,.21,a))
    p[:,1:2]-=drop*(1.-arm)*(.147*fan+.038*(1.-high)*flute+.047*side*front)
    p[:,0:1]+=drop*hem*(-.088*side*front+.039*flute)
    p[:,2:3]+=drop*(.117*front+.036*flute)*hem
    # Delayed response to the lift, strongest in the lower panels.
    return p
for i in range(156):
    result[i]=detail(i,result[i])
for i in range(68,163):
    w=f(67,85,i)*(1.-f(149,163,i))*.54
    result[i]+=w*(initial[i-2]-initial[i])*(1.-high)*(1.-arm)
# Minimize local acceleration in the rest frame of the elbow. Preserve a
# separating direction as a fold curls around the outside of the joint.
for j,sgn in [(1,1.),(5,-1.)]:
    start,end=68,106
    mask=(side[:,0]==sgn)&(y[:,0]>1.17)
    ids=np.flatnonzero(mask)
    centres=np.array([frames[i][1][j] for i in range(start,end)])[:,None,:]
    q=result[start:end,ids]-centres
    radius=norm(q)
    fixed=q.copy()
    # Project the smoothed path back towards its original radial distance,
    # allowing creases to move around the sleeve instead of through it.
    for it in range(16):
        avg=(q[2:]+q[:-2])*.5
        axis=unit(avg)
        shift=avg-q[1:-1]
        smooth=f(.001,.016,norm(shift))*.68+.12
        smooth*=1.-f(.142,.235,radius[1:-1])
        goal=axis*(.56*norm(avg)+.44*radius[1:-1])
        q[1:-1]+=smooth*(goal-q[1:-1])+.035*(fixed[1:-1]-q[1:-1])
    result[start:end,ids]=q+centres
for i in range(211):
    p=result[i]
    if 66<=i<=110:
        relax(p,.94)
        relax(p,.86)
    if i<153:fit(i,p,True)
    p[:,1]=np.maximum(p[:,1],.018)
    assert np.isfinite(p).all()
    output[i]=p
    if i%50==0:print('Finish',i,flush=True)
output.flush()
