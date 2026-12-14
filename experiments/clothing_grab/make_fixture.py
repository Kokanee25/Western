"""Generate a synthetic single-panel test coupon in metres. No character or garment inputs."""
from pathlib import Path
import json, math, struct, hashlib
from math import exp,sin,cos,sqrt
from validate import cross,sub,dot,validate
out=Path('private')
out.mkdir(exist_ok=True)
name='wool_test'
w,h=111,101
step=.004
def norm(v):return [a/sqrt(dot(v,v)) for a in v]
def point(i,j,f):
    x=(i-55)*step
    y=(j-62)*step
    u=x+.072
    r=sqrt(u*u+y*y)
    z=-1.47*x*x-.36*y*y+.002*sin(72*x+9*y)+.001*sin(140*x+7*y)
    # A narrow vertical tuck and wider radiating folds on each side.
    a=math.atan2(y,u)
    edge=max(0,min(1,(-x-.039)/.020))
    f*=edge*edge*(3-2*edge)
    lift=.034*exp(-(u/.014)**2-(y/.054)**2)+.012*exp(-(u/.042)**2-(y/.073)**2)
    folds=.005*sin(9*a+44*r)*exp(-((r-.059)/.035)**2)*min(1,r/.04)
    return (x-f*.009*math.tanh(u/.016)*exp(-(r/.058)**2),y-f*.12*y*exp(-(r/.065)**2),z+f*(lift+folds))
def grid(f):
    p=[point(i,j,f) for j in range(h) for i in range(w)]
    n=[norm(cross(sub(point(i+1,j,f),point(i-1,j,f)),sub(point(i,j+1,f),point(i,j-1,f)))) for j in range(h) for i in range(w)]
    return p,n
p,n=grid(0)
q,m=grid(1)
uv=[(i/(w-1),j/(h-1)) for j in range(h) for i in range(w)]
ix=[]
for j in range(h-1):
    for i in range(w-1):
        k=j*w+i
        if i==37 and j==62:tri=len(ix)//3
        ix.extend([k,k+1,k+w,k+1,k+w+1,k+w])
corners=ix[tri*3:tri*3+3]
P,Q,R=[p[i] for i in corners]
N=norm(cross(sub(Q,P),sub(R,P)))
T=norm(sub(Q,P))
mask=bytearray()
for i,(x,y,z) in enumerate(p):
    r=math.hypot(x+.072,y)
    if r>.143:continue
    k=max(0,min(1,(.143-r)/.127))
    edge=max(0,min(1,(-x-.039)/.020))
    a=k*k*(3-2*k)*edge*edge*(3-2*edge)
    c=max(0,min(1,(.032-r)/.022))
    c=min(c,a)
    mask.extend(struct.pack('<I8B',i,*[round(t*255) for t in (c,a,c,a,0,0,0,.8)]))
blob=bytearray()
views=[]
acc=[]
def arr(rows,kind,fmt='f'):
    while len(blob)%4:blob.append(0)
    start=len(blob)
    for row in rows:blob.extend(struct.pack('<'+str(len(row))+fmt,*row))
    views.append(dict(buffer=0,byteOffset=start,byteLength=len(blob)-start))
    acc.append(dict(bufferView=len(views)-1,componentType=5126 if fmt=='f' else 5123,count=len(rows),type=kind,min=list(map(min,zip(*rows))),max=list(map(max,zip(*rows)))))
    return len(acc)-1
shape='sc_grip_collar_right_gather'
prim=dict(attributes=dict(POSITION=arr(p,'VEC3'),NORMAL=arr(n,'VEC3'),TEXCOORD_0=arr(uv,'VEC2')),indices=arr([(i,) for i in ix],'SCALAR','H'),material=0,targets=[dict(POSITION=arr([sub(b,a) for a,b in zip(p,q)],'VEC3'),NORMAL=arr([sub(b,a) for a,b in zip(n,m)],'VEC3'))])
g=dict(asset={'version':'2.0'},scene=0,scenes=[dict(nodes=[0])],nodes=[dict(mesh=0)],meshes=[dict(primitives=[prim],extras=dict(targetNames=[shape]))],materials=[dict(name='wool')],buffers=[dict(byteLength=len(blob))],bufferViews=views,accessors=acc)
js=json.dumps(g).encode()
js+=b' '*(-len(js)%4)
glb=struct.pack('<4sIII4s',b'glTF',2,28+len(js)+len(blob),len(js),b'JSON')+js+struct.pack('<I4s',len(blob),b'BIN\0')+blob
def save(ext,data):
    file=name+ext
    (out/file).write_bytes(data)
    return dict(file=file,sha256=hashlib.sha256(data).hexdigest())
anchor=dict(node=0,primitive=0,triangle=tri,corners=corners,bary=[.4,.3,.3],normal=N,tangent=T)
region=dict(id='collar_right',anchor=anchor,patches=[dict(node=0,primitive=0,role='shell',byte_offset=0,count=len(mask)//12)],shapes=dict(gather=shape),pad_offset_m=.0008,radius_m=.143,max_pull_m=.043,reach_m=.72)
d=dict(version='1.0.0',garment_id=name,kind='sack_coat',rig_id='fixture_static',glb=save('.glb',glb),masks=save('.grip.bin',mask),layer=30,covers=['shirt','waistcoat'],lod=0,materials={'0':dict(thickness_m=.003,stiffness=.65,damping_ratio=1.0,recovery_s=.18,wrinkle_m=.002)},regions=[region])
path=out/(name+'.grip.json')
path.write_text(json.dumps(d,indent=2)+'\n')
print(validate(path,True))
