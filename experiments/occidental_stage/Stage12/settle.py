"""Distribute the shoulder roll across consecutive poses in elbow space."""
from wool import *
results=np.memmap(BASE/'wool.bin',dtype='f',mode='r+',shape=(211,len(v),3))
initial=np.memmap(BASE/'work/finish.bin',dtype='f',mode='r',shape=results.shape)
results[63:112]=initial[63:112]
for j in [1,5]:
    start,end=(72,104) if j==1 else (68,100)
    origin=np.asarray([frames[i][1][j] for i in range(start,end)])[:,None,:]
    region=initial[start:end]-origin
    jump=norm(np.diff(region,n=2,axis=0)).max(0)[:,0]>.05
    ids=np.flatnonzero(jump & ((x[:,0]>0)==(j==1)))
    # Widen the patch into the surrounding sleeve with a falloff based
    # on rest distances. Use the same amount at UV splits.
    distance=np.min(norm(v[:,None]-v[ids]),axis=1)
    chosen=np.flatnonzero(distance[:,0]<.112)
    w=1.-f(.018,.11,distance[chosen])
    original=region[:,chosen]
    source=original.copy()
    angle=np.linspace(0.,1.,end-start)[:,None,None]
    phase=f(.16,.79,angle)
    away=np.array([.42 if j==1 else -.42,.62,-.88],dtype='f')
    travel=mix(original[5],original[-7],phase)+away*.139*np.sin(phase*np.pi)
    p=mix(source,travel,w*f(.01,.2,angle)*(1.-f(.76,.98,angle)))
    for k in range(25):
        avg=.5*(p[:-2]+p[2:])
        smoothed=mix(avg,source[1:-1],.38*(1.-w))
        goal=unit(smoothed)*np.maximum(norm(smoothed),.116*w+.078*(1.-w))
        p[1:-1]=mix(p[1:-1],goal,w*.71)
    for local,i in enumerate(range(start,end)):
        results[i,chosen]=p[local]+origin[local]
for i in range(68,104):
    p=results[i].copy()
    relax(p,.77)
    fit(i,p,True)
    results[i]=p
results.flush()
delta=norm(np.diff(results[63:112],n=2,axis=0))[:,:,0]
for i,row in enumerate(delta):
    if row.max()>.06:print('peak',i+64,round(row.max()*1000),row.argmax(),np.round(v[row.argmax()],2))
print('max jump',delta.max())
