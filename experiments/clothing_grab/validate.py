"""Offline preflight. pip install jsonschema. No import of model code or network requests."""
import hashlib,json,math,struct,sys
from pathlib import Path
from jsonschema import Draft202012Validator
SCHEMA=Path(__file__).resolve().parents[2]/'docs/characters/clothing_interaction.schema.json'
def require(ok,why):
    if not ok: raise ValueError(why)
def dot(a,b):return sum(i*j for i,j in zip(a,b))
def sub(a,b):return [i-j for i,j in zip(a,b)]
def cross(a,b):return [a[i-2]*b[i-1]-a[i-1]*b[i-2] for i in range(3)]
def validate(path,fixture=False):
    path=Path(path)
    d=json.loads(path.read_bytes())
    Draft202012Validator(json.loads(SCHEMA.read_bytes())).validate(d)
    def read(k,ext):
        f=d[k]
        require(path.name==f['file'].removesuffix(ext)+'.grip.json','stem mismatch')
        b=path.with_name(f['file']).read_bytes()
        require(hashlib.sha256(b).hexdigest()==f['sha256'],k+' digest mismatch')
        return b
    glb=read('glb','.glb')
    masks=read('masks','.grip.bin')
    magic,v,total,n,kind=struct.unpack_from('<4sIII4s',glb)
    require((magic,v,total,kind)==(b'glTF',2,len(glb),b'JSON'),'GLB header')
    g=json.loads(glb[20:20+n])
    size,kind=struct.unpack_from('<I4s',glb,20+n)
    b=memoryview(glb)[28+n:]
    require(kind==b'BIN\0' and len(b)==size and len(g['buffers'])==1 and 'uri' not in g['buffers'][0] and not any('uri' in im for im in g.get('images',[])),'embedded GLB only')
    def get(i,t,types=(5126,)):
        a=g['accessors'][i]
        view=g['bufferViews'][a['bufferView']]
        require('sparse' not in a and view['buffer']==0 and 'EXT_meshopt_compression' not in view.get('extensions',{}),'unsupported accessor')
        require(a['componentType'] in types and a['type']==t,'attribute type')
        fmt='<'+{'SCALAR':'1','VEC2':'2','VEC3':'3','VEC4':'4'}[t]+{5121:'B',5123:'H',5125:'I',5126:'f'}[a['componentType']]
        width=struct.calcsize(fmt)
        step=view.get('byteStride',width)
        off=a.get('byteOffset',0)
        require(a['count']>0 and step>=width and off>=0 and off+(a['count']-1)*step+width<=view['byteLength'],'accessor bounds')
        v=[struct.unpack_from(fmt,b,view.get('byteOffset',0)+off+j*step) for j in range(a['count'])]
        require(all(math.isfinite(z) for row in v for z in row),'nonfinite')
        return v
    seen=set()
    slices=[]
    for r in d['regions']:
        key=r['id']
        require(key not in seen,'duplicate region')
        seen.add(key)
        a=r['anchor']
        require(abs(sum(a['bary'])-1)<1e-5,'barycentric sum')
        N,T=a['normal'],a['tangent']
        require(max(abs(dot(N,N)-1),abs(dot(T,T)-1),abs(dot(N,T)))<1e-4,'frame')
        surfaces=set()
        for patch in r['patches']:
            k=patch['node'],patch['primitive']
            require(k not in surfaces,'duplicate patch')
            surfaces.add(k)
            node=g['nodes'][k[0]]
            mesh=g['meshes'][node['mesh']]
            prim=mesh['primitives'][k[1]]
            require(prim.get('mode',4)==4 and 'KHR_draco_mesh_compression' not in prim.get('extensions',{}),'indexed triangles only')
            require(str(prim['material']) in d['materials'] and 0<=prim['material']<len(g['materials']),'missing response')
            attr=prim['attributes']
            pos=get(attr['POSITION'],'VEC3')
            normals=get(attr['NORMAL'],'VEC3')
            count=len(pos)
            require(len(normals)==len(get(attr['TEXCOORD_0'],'VEC2'))==count,'attribute count')
            ix=[x[0] for x in get(prim['indices'],'SCALAR',(5121,5123,5125))]
            require(len(ix)%3==0 and max(ix)<count,'bad index')
            if not fixture:
                skin=g['skins'][node['skin']]
                js=get(attr['JOINTS_0'],'VEC4',(5121,5123))
                ws=get(attr['WEIGHTS_0'],'VEC4',(5121,5123,5126))
                scale={5121:255,5123:65535,5126:1}[g['accessors'][attr['WEIGHTS_0']]['componentType']]
                require(len(js)==len(ws)==count and 'JOINTS_1' not in attr and all(max(row)<len(skin['joints']) for row in js),'skin joints')
                require((scale==1 or g['accessors'][attr['WEIGHTS_0']].get('normalized')) and all(min(w)>=0 and abs(sum(w)/scale-1)<.001 for w in ws),'skin weights')
            names=mesh['extras']['targetNames']
            require(len(set(names))==len(names)==len(prim['targets']),'target slots')
            for suffix,name in r['shapes'].items():
                require(name=='sc_grip_'+key+'_'+suffix and name in names,'target name')
                target=prim['targets'][names.index(name)]
                for channel in ['POSITION','NORMAL']+(['TANGENT'] if 'TANGENT' in attr else []):
                    require(len(get(target[channel],'VEC3'))==count,'target count')
            start=patch['byte_offset']
            end=start+12*patch['count']
            slices.append((start,end))
            weights={}
            prev=-1
            for row in struct.iter_unpack('<I8B',masks[start:end]):
                i,core,fall,comp,tens,seam,button,lining,rec=row
                require(prev<i<count and core<=fall and not(core and button),'bad mask')
                require(patch['role']=='lining' or not lining,'lining on shell')
                weights[i]=core
                prev=i
            if k==(a['node'],a['primitive']):
                j=3*a['triangle']
                corners=ix[j:j+3]
                require(corners==a['corners'] and patch['role']=='shell','anchor corners')
                require(all(weights.get(i)==255 for i in corners),'anchor core')
                p,q,s=[pos[i] for i in corners]
                gn=cross(sub(q,p),sub(s,p))
                require(dot(gn,N)>1e-12 and all(dot(normals[i],N)>0 for i in corners),'winding')
        require((a['node'],a['primitive']) in surfaces,'missing anchor surface')
    cursor=0
    for start,end in sorted(slices):
        require(start==cursor,'mask slice layout')
        cursor=end
    require(cursor==len(masks),'mask size')
    return d['garment_id'],len(seen),cursor//12
if __name__=='__main__':
    print('PASS',validate(sys.argv[1],'--fixture' in sys.argv))
