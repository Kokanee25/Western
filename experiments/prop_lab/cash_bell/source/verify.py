from pathlib import Path
import numpy as np,json,sys,struct,traceback
from PIL import Image
from collections import Counter
here=Path(__file__).resolve().parent
root=here.parent/'CashDetails'
s=(here/'check.txt').read_text()
exec(s[s.index('def check_uv'):s.index('for lod in [0,1]')])
def check(record):
 name=record['id']
 dest=root/name
 forms=record['parts']
 res=record['atlas']
 counts=record['counts']
 from pieces import registry
 lo,hi={'counter':(1000,3000),'small':(500,1500),'furniture':(3000,6000)}[registry[name][1]]
 assert lo<=counts[0]<=hi,(counts,lo,hi)
 for lod,count in enumerate(counts):
  src=dest/(name+('_LOD1' if lod else '')+'.glb')
  blob=src.read_bytes()
  magic,version,size,l,m=struct.unpack('<4s4I',blob[:20])
  assert size==len(blob) and magic==b'glTF' and version==2
  gl=json.loads(blob[20:20+l]);data=blob[28+l:]
  def view(i):
   b=gl['bufferViews'][i];j=b['byteOffset']
   return data[j:j+b['byteLength']]
  def get(i):
   a=gl['accessors'][i];return np.frombuffer(view(a['bufferView']),'<f4' if a['componentType']==5126 else '<u2').reshape(a['count'],-1)
  assert len(gl['materials'])==1 and len(gl['images'])==2 and len(gl['nodes'])==len(forms)+sum(map(bool,forms.values()))
  for i,kind in enumerate(('albedo','orm')):
   fn=dest/(name+'_'+kind+'.png')
   assert view(gl['images'][i]['bufferView'])==fn.read_bytes() and Image.open(fn).size==(res,res)
  positions=[];total=0;density=[];atlas=[]
  for j,key in enumerate(forms):
   node=gl['nodes'][gl['scenes'][0]['nodes'][j]]
   assert node['name']==key
   if forms[key]:assert gl['nodes'][node['children'][0]]['name']=='Grain_'+forms[key]
   p=gl['meshes'][node['mesh']]['primitives'][0];attr=p['attributes']
   v=get(attr['POSITION'])+node['translation'];uv=get(attr['TEXCOORD_0'])*res;n=get(attr['NORMAL'])
   assert np.max(abs(np.linalg.norm(n,axis=1)-1))<.001,(key,'bad normal')
   idx=get(p['indices']).reshape(-1,3)
   total+=len(idx);positions.append(v)
   xyz=v[idx];tex=uv[idx];atlas.extend(tex)
   edge=Counter()
   _,ids=np.unique(v,axis=0,return_inverse=True)
   for a,b,c in ids[idx]:
    for t,q in ((a,b),(b,c),(c,a)):edge[(t,q)]+=1
   assert all(s==edge[(b,a)] for (a,b),s in edge.items()),key
   cross=np.cross(xyz[:,1]-xyz[:,0],xyz[:,2]-xyz[:,0])
   assert (cross*xyz[:,0]).sum()>0,(key,'volume')
   area=np.linalg.norm(cross,axis=1)
   det=np.abs(np.linalg.det(tex[:,1:]-tex[:,:1]))
   assert area.min()>0 and det.min()>0,(key,area.min(),det.min())
   density.append(np.sqrt(det/area).min())
  v=np.vstack(positions)
  assert total==count and np.min(atlas)>0 and np.max(atlas)<res
  assert min(density)>32,(min(density),list(forms)[np.argmin(density)])
  check_uv(np.array(atlas))
  print(src.name,count,round(min(density)),np.ptp(v,axis=0).round(4),'verified')
if __name__=='__main__':
 failed=[]
 for f in root.glob('*/dimensions.json'):
  obj=json.loads(f.read_text())
  if 'parts' not in obj:continue
  try:check(obj)
  except Exception:failed.append(f.parent.name);traceback.print_exc()
 print('Failed',failed)
 sys.exit(bool(failed))
