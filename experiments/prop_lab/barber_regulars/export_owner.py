"""Optional. Bake an owner's UVs and soap height into a portable GLB without Godot."""
from pathlib import Path
import struct,json,sys
root=Path(__file__).resolve().parent
people={p['id']:p for p in json.loads((root/'regulars.json').read_text(encoding='utf8'))}
def make(owner):
    person=people[owner]
    tile=person['tile']
    b=(root/'shaving_mug.glb').read_bytes()
    size=struct.unpack_from('<I',b,12)[0]
    scene=json.loads(b[20:20+size])
    buf=bytearray(b[size+28:])
    for mesh in scene['meshes']:
        cup=mesh['name']=='cup'
        key,fmt=('TEXCOORD_0','<ff') if cup else ('POSITION','<fff')
        a=scene['accessors'][mesh['primitives'][0]['attributes'][key]]
        bv=scene['bufferViews'][a['bufferView']]
        start=bv.get('byteOffset',0)+a.get('byteOffset',0)
        step=bv.get('byteStride',struct.calcsize(fmt))
        height=lambda y:.016+(y-.016)*person['soap']
        for i in range(a['count']):
            pos=start+step*i
            v=list(struct.unpack_from(fmt,buf,pos))
            if cup:
                if v[1]>=.16:continue
                v[0]+=tile%4*.25
                v[1]+=tile//4*168/1024
            else:
                v[1]=height(v[1])
            struct.pack_into(fmt,buf,pos,*v)
        if not cup:
            for k in ('min','max'):
                a[k][1]=height(a[k][1])
            normals=scene['accessors'][mesh['primitives'][0]['attributes']['NORMAL']]
            nv=scene['bufferViews'][normals['bufferView']]
            for i in range(normals['count']):
                pos=nv.get('byteOffset',0)+normals.get('byteOffset',0)+i*nv.get('byteStride',12)
                x,y,z=struct.unpack_from('<fff',buf,pos)
                y/=person['soap']
                norm=(x*x+y*y+z*z)**.5
                struct.pack_into('<fff',buf,pos,x/norm,y/norm,z/norm)
    scene['scenes'][0]['extras']={'person_id':owner,'slot':person['slot']}
    js=json.dumps(scene,separators=(',',':')).encode()
    js+=b' '*(-len(js)%4)
    return struct.pack('<4s4I',b'glTF',2,28+len(js)+len(buf),len(js),0x4e4f534a)+js+struct.pack('<II',len(buf),0x004e4942)+buf
if __name__=='__main__':
    if len(sys.argv)!=2 or sys.argv[1] not in [*people,'all']:
        sys.exit('python export_owner.py <all or one ID>\n'+', '.join(people))
    out=root/'exports'
    out.mkdir(exist_ok=True)
    for owner in people if sys.argv[1]=='all' else [sys.argv[1]]:
        path=out/('shaving_mug_'+owner+'.glb')
        path.write_bytes(make(owner))
        print(path.name)
