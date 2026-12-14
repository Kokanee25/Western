"""Isolated mutation checks. Never modify the input trio."""
import json,random,shutil,tempfile
from pathlib import Path
from validate import validate
from jsonschema import ValidationError
def run():
    tests=['bad_hash','bad_corner','bad_sum','bad_tangent','bad_name','bad_slice','version','dup_id','wrong_rig','valid']
    random.shuffle(tests)
    for label in tests:
        with tempfile.TemporaryDirectory() as tmp:
            for source in Path('private').glob('wool_test.*'):
                shutil.copyfile(source,Path(tmp)/source.name)
            path=Path(tmp)/'wool_test.grip.json'
            d=json.loads(path.read_bytes())
            r=d['regions'][0]
            a=r['anchor']
            if label=='bad_hash':d['glb']['sha256']='0'*64
            if label=='bad_corner':a['corners'].reverse()
            if label=='bad_sum':a['bary'][0]=0
            if label=='bad_tangent':a['tangent']=a['normal']
            if label=='bad_name':r['shapes']['gather']='incorrect'
            if label=='bad_slice':r['patches'][0]['count']-=1
            if label=='version':d['version']='2.0.0'
            if label=='dup_id':d['regions'].append(r)
            if label=='wrong_rig':d['rig_id']='studio_t1'
            path.write_text(json.dumps(d))
            try:validate(path,label!='wrong_rig')
            except (ValidationError,ValueError,KeyError,IndexError):
                if label=='valid':raise
            else:
                if label!='valid':raise RuntimeError(label+' accepted')
    print('PASS',len(tests),'preflight cases')
if __name__=='__main__':run()
