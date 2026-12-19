"""Compare the exact playback vertex streams against skinned underlayers."""
from motion import *
import csv
import bpy
from mathutils.bvhtree import BVHTree

def tree(p,faces):
    return BVHTree.FromPolygons(p.tolist(),faces.tolist(),all_triangles=True)
def mapping(k):
    p,idx,_,_=body[k]
    # Ignore the legs below the jacket in all three underlayers.
    ids,local=np.unique(idx[(p[:,1]>.50)[idx].any(axis=1)],return_inverse=True)
    return ids,local.reshape(-1,3)
layers=[mapping(k) for k in range(3)]
def check(i,coat):
    rig=frames[i][1]
    jacket=tree(coat,tri)
    row=[i]
    for k,(ids,faces) in enumerate(layers):
        points=skin(k,i,ids)
        pairs=jacket.overlap(tree(points,faces))
        if not pairs:
            row.extend([0]*6)
            continue
        piece,layer=np.asarray(pairs).T
        hit=faces[layer]
        row.append(len(hit))
        for j in [0,4,1,5]:
            near=norm(points-rig[j])[:,0] < (.145 if j in (0,4) else .105)
            row.append(near[hit].any(axis=1).sum())
        row.append((points[hit,1].max(1)>1.26).sum())
    return row
def analyze(src,output,step=1):
    data=np.memmap(src,dtype='<f4',mode='r',shape=(211,len(v),3))
    rows=[]
    with open(BASE/(output+'.csv'),'w',newline='') as stream:
        w=csv.writer(stream)
        w.writerow(['frame']+[k+'_'+z for k in ('shirt','skin','vest') for z in ('all','shoulder_R','shoulder_L','elbow_R','elbow_L','upper')])
        sub=output=='midpoint'
        for i in (range(48,114) if sub else range(0,211,step)):
            row=check(i,(data[i]+data[i+1])*.5 if sub else data[i])
            if sub:row[0]+=.5
            rows.append(row);w.writerow(row)
            if i%30==0:stream.flush()
    hits=np.array(rows)[:,1:].reshape(-1,3,6)
    print('Frames',len(rows),'all / R L shoulders / R L elbows / above 1.26 m')
    print('Frames with hits per layer',np.count_nonzero(hits,axis=0))
    print('Pairs',hits.sum(axis=0))
    print('Shoulder frames',np.count_nonzero(hits[:,:,1:3].sum(axis=(1,2))))
    print('Elbow frames',np.count_nonzero(hits[:,:,3:5].sum(axis=(1,2))))
    print('Largest change of step (mm), shrug',round(float(norm(np.diff(data[58:113],n=2,axis=0)).max())*1000,2))
if __name__=='__main__':
    analyze(sys.argv[1],sys.argv[2],int(sys.argv[3]) if len(sys.argv)>3 else 1)
