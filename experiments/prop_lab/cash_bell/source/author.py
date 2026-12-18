from finish import *
import os
jobs=[f for f,k in registry.values()]
def output(fun):
 build(fun)
 dest=root/g.asset
 dest.mkdir(exist_ok=True,parents=True)
 (dest/'previews').mkdir(exist_ok=True)
 mapping=pack()
 info0=list(charts)
 print('paint',g.asset,len(mapping),flush=True)
 make_images(dest,mapping)
 high={k:get(d,mapping) for k,d in data.items()}
 lower=None
 if g.dual:
  build(fun,1)
  assert len(charts)==len(info0) and [c[2] for c in charts]==[c[2] for c in info0]
  lower={k:get(d,mapping) for k,d in data.items()}
 return dest,high,lower
def export(fun):
 dest,high,lower=output(fun)
 s=(here/'blend_export.txt').read_text()
 s=s.replace('from form import *','').replace('dressing_case',g.asset).replace('No. 4 | walnut, marble and silver',g.asset+' | shared atlas').replace('Dressing case | walnut, gilt, marble and glass',g.asset+' | Salt Creek')
 s=s[:s.index('  if j==0:')]+"""  v,f,uv,smooth=(lower if lod else high)[name]
"""+s[s.index('  shift=pivot'):]
 s=s.replace('u/2048,1-w/2048','u,w').replace('model(1);model(0)','if lower:model(1)\nmodel(0)').replace('tag.empty_display_size=.04','tag.empty_display_size=extent*.015').replace('view_distance=4.1','view_distance=extent*1.94').replace('(0,0,1.07)','(center[0],-center[2],center[1])').replace('img','img')
 s=s[:s.index('sys.stdout.flush()')]
 pts=np.vstack([v[0] for v in high.values()])
 extent=float(np.ptp(pts,axis=0).max())
 center=(pts.min(0)+pts.max(0))/2
 counts=[sum(len(face)-2 for d in m.values() for face in d[1]) for m in [high,lower] if m]
 print(g.asset,counts,flush=True)
 context={**globals(),**locals(),'forms':grain.copy(),'pivot':pivot.copy()}
 exec(s,context)
 dims=np.ptp(pts,axis=0)
 record=dict(id=g.asset,counts=counts,size=dims.tolist(),min=pts.min(0).tolist(),parts=grain,atlas=g.res,pivots={k:(p/1000).tolist() for k,p in pivot.items()})
 (dest/'dimensions.json').write_text(json.dumps(record,indent=1))
 print('COMPLETE',g.asset,flush=True)
if __name__=='__main__':
 import traceback
 errors=[]
 for f in jobs:
  if len(sys.argv)>1 and f.__name__ not in sys.argv:continue
  try:export(f)
  except Exception:
   traceback.print_exc();errors.append(f.__name__)
 print('FAILED',errors,flush=True)
 sys.stderr.flush();os._exit(1 if errors else 0)
