"""Check the bundled playtest observations. No game or network access required."""
import hashlib,json
from pathlib import Path
root=Path(__file__).resolve().parent
def capture(file):
    rows=[json.loads(s) for s in (root/file).read_text(encoding='utf-8').splitlines()]
    assert all(r['row']==i for i,r in enumerate(rows,1))
    return [None]+rows
def seen(row,part):
    return next(x['shown_at'] for section in ('text','log') for x in row['screen'][section] if part in x['text'])
r=capture('route.jsonl')
p=capture('probe.jsonl')
assert hashlib.sha256((root/'slot1.save').read_bytes()).hexdigest()=='61ce94dbf3f5bd409be3a9db96dccc866e803a89cabd88a499f6776a4550b7a7'
assert r[19]['facts']['sheriff.care']=='left him'
assert r[187]['facts']['day1.editor']=='told'
assert r[371]['player']['drink']['holding']=='' and r[377]['walked_m']==0
assert r[397]['player']['drink']['holding']=='shot_glass' and r[402]['player']['drink']['last']=='dropped'
assert r[397]['player']['wounds']==0 and r[402]['player']['wounds']==1
assert r[411]['player']['carry']['carrying']=='earl'
assert r[447]['facts']['nolaw.earl_died']=='door'
assert r[469]['facts']['nolaw.carry']=='laid'
assert round(seen(r[466],'Notebook: Nothing more')-seen(r[450],'Carry him in to the front room'),2)==6.60
print('Walk-away, poker glass, injury and handoff checked.')
assert len(r[501]['facts'])==52
for i in [510,519,559,584]:
    assert r[i]['facts']==r[501]['facts'] and r[i]['when']==r[501]['when']
for i in [508,566]:
    assert r[i]['player']['at']==r[499]['player']['at'] and r[i]['player']['purse']==275
for i in [507,556]:
    assert seen(r[i],'Hold E: hold him') and seen(r[i],'Stay about town')
for i in [542,574]:
    assert r[i]['moment']=='sheriff_dies' and r[i]['waiting']=='hold' and r[i]['beat']==6 and not r[i]['hold']['cast']
print('Two failing reloads checked. The 52 story values and timestamps matched.')
assert p[10]['facts']==r[501]['facts']
assert 'nolaw.sheriff' not in p[32]['facts'] and p[31]['clock']=='07:18'
assert p[83]['hold']['cast']==['doctor','wife'] and p[83]['you_to_cot_m']==2.9
assert p[152]['facts']['nolaw.held_him'] is False
assert p[168]['done'] and p[173]['facts']['nolaw.deputy'] and p[173]['facts']['nolaw.acting']=='doctor'
assert round(seen(p[167],'We bury him')-seen(p[164],'funeral'),2)==23.8
print('Diagnostic comparison and funeral cue timing checked.')
a=json.loads((root/'retry-opening.json').read_text(encoding='utf-8'))
assert a['summary']['finished'] and any(x.get('taken_in_by')=='you' and x.get('care')=='good' for x in a['observations'])
print('Rescue script completed with player handoff.')
