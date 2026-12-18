import bpy,json,os,sys
from pathlib import Path
here=Path(__file__).parent.resolve()
for f in sorted((here.parent/"CashDetails").glob("*/dimensions.json")):
 d=json.loads(f.read_text())
 if "parts" not in d:continue
 k=d["id"];root=here.parent/'CashDetails'/k
 bpy.ops.wm.open_mainfile(filepath=str(root/(k+'.blend')))
 objs=[o for o in bpy.context.scene.objects if o.type=='MESH']
 assert set(o.name for o in objs)==set(d['parts'])
 assert len(set(o.data.materials[0] for o in objs))==1
 assert sum(len(o.data.loop_triangles) for o in objs)==d['counts'][0]
 assert all(o.type in ('MESH','EMPTY') for o in bpy.context.scene.objects)
 for o in objs:
  assert tuple(o.scale)==(1,1,1) and tuple(o.rotation_euler)==(0,0,0)
  assert len(o.data.uv_layers)==1
  if d['parts'][o.name]:assert o.children[0].name.startswith("Grain_"+d['parts'][o.name])
 imgs=[im for im in bpy.data.images if im.packed_file]
 assert len(imgs)==2
 for im in imgs:assert im.packed_file.data==(root/im.name).read_bytes()
 print('PASS',k,len(objs),flush=True)
sys.stdout.flush()
os._exit(0)
