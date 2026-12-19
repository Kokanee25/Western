"""Filter in material space while retaining the lapel profile and cuff stitching."""
from shrug import *
def fair():
    p=np.memmap(BASE/'work/rough.bin',dtype='f',mode='r',shape=shape)
    result=p.copy()
    # Set a wide time window only for the points on fast moving creases.
    # Overlapping windows prevent switching from one projection to another.
    for start,end in [(0,15),(47,117)]:
        take=p[start:end]
        jump=norm(np.diff(take,n=2,axis=0))
        gain=f(.009,.039,jump.max(axis=0))
        temp=mix(smooth(take,.79),smooth(take,2.15),gain[None])
        if start==0:
            temp=mix(take,temp,f(1,7,np.arange(end)[::-1])[:,None,None])
        else:
            phase=np.arange(len(take))
            temp=mix(take,temp,(f(0,10,phase)*(1.-f(len(phase)-12,len(phase)-1,phase)))[:,None,None])
        result[start:end]=temp
    # Relax the folded collar over its original seam neighbours. Keep the
    # undercollar and edge piping together by smoothing offsets from rest.
    start=sum(len(q[0]) for q in groups[:2])
    ref=v[start:]
    _,ids,ix=np.unique(ref.round(5),axis=0,return_index=True,return_inverse=True)
    ix=ix.reshape(-1)
    edges=ix[groups[2][1]][:,[0,1,1,2,2,0]].reshape(-1,2)
    edges=np.unique(np.sort(edges,axis=1),axis=0)
    both=np.vstack([edges,edges[:,::-1]])
    pivot=ref[ids]
    mask=f(1.24,1.375,pivot[:,1:2])
    count=np.bincount(both[:,0],minlength=len(ids)).clip(1)[:,None]
    for i in range(54,112):
        weight=f(54,72,i)*(1.-f(96,112,i))*.55*mask
        x=result[i,start+ids].copy()
        for _ in range(5):
            displacement=x-pivot
            avg=np.column_stack([np.bincount(both[:,0],weights=a,minlength=len(ids)) for a in displacement[both[:,1]].T])/count
            x+=weight*(avg-displacement)
        result[i,start:]=x[ix]
    return result
if __name__=='__main__':
    result=fair()
    stats(result)
    assert np.isfinite(result).all()
    result.tofile(BASE/'work/fair.bin')
