"""Compare all three wool parts with shirt and skin around both posed elbows."""
import sys
from motion import *
import bpy
from mathutils.bvhtree import BVHTree
def small(p,idx):
    ids, ix=np.unique(idx,return_inverse=True)
    return BVHTree.FromPolygons(p[ids].tolist(),ix.reshape(-1,3).tolist(),all_triangles=True)
def region(p,idx,center):
    # Include triangles touching the elbow neighbourhood even when a
    # corner lies outside it. Keep the selection identical for both takes.
    return (np.sum((p-center)**2,axis=1)<.105**2)[idx].any(axis=1)
def compare(i,wool):
    bones=frames[i][1]
    row=[i]
    for j in [1,5]:
        elbow=bones[j]
        # Broad phase includes entire long, stretched faces.
        xyz=wool[tri]
        mask=((xyz.max(1)>elbow-.15)&(xyz.min(1)<elbow+.15)).all(1)
        if not mask.any():
            row.extend([0,0]);continue
        tree=small(wool,tri[mask])
        for k in range(2):
            p,idx,_,_=body[k]
            ids=members[k]
            points=skin(k,i,ids)
            faces=local[k]
            nearby=faces[region(points,faces,elbow)]
            hits=tree.overlap(small(points,nearby)) if len(nearby) else []
            row.append(len(hits))
            if hits and i%10==0 and k==0:
                ids2=np.unique(tri[mask][[h[0] for h in hits]])
                print(i,j,len(hits),'arm min/max',np.round([arm[ids2].min(),arm[ids2].max()],2),'height',np.round([y[ids2].min(),y[ids2].max()],2))
    return row
members=[];local=[]
for p,idx,_,_ in body:
    # Upper part of the actor, including hands, arms and torso.
    ids,ix=np.unique(idx[(p[:,1]>.55)[idx].any(1)],return_inverse=True)
    members.append(ids)
    local.append(ix.reshape(-1,3))
if __name__=='__main__':
    mode=sys.argv[1]
    if mode!='baseline':
        data=np.memmap(BASE/'wool.bin',dtype='<f4',mode='r',shape=(211,len(v),3))
    rows=[]
    for i in range(0,211,int(sys.argv[2]) if len(sys.argv)>2 else 1):
        p=paths(i)[0] if mode=='baseline' else data[i]
        rows.append(compare(i,p))
    rows=np.array(rows)
    np.savetxt(BASE/(mode+'.csv'),rows,fmt='%d',delimiter=',',header='frame,right_shirt,right_skin,left_shirt,left_skin',comments='')
    print(mode,len(rows),'frames with crossings',int(np.any(rows[:,1:],axis=1).sum()),(rows[:,1:]>0).sum(axis=0),'pairs',rows[:,1:].sum(axis=0))
    sys.stdout.flush()
