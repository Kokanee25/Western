from pathlib import Path
import json,numpy as np
from PIL import Image
from lettering import *
p=Path(__file__).resolve().parent
s=(p/'lettering.py').read_text(encoding='utf8')
s=s.replace("word(a,50,38,69 if key!='foundry' else 61,19,ink,weight=1.28);word(b,50,68,60 if key!='soapstamp' else 50,13,ink)","word(owner,50,54,78 if len(owner)>7 else 61,53,ink,True,1.14,arch=-6)")
s=s.replace("else:rule(3,8,red,1.22)","else:pass")
s=s.replace("bg,ink,red='#916541','#483226','#614432'","bg,ink,red='#79513a','#241c17','#614432'")
exec(s)
roster=json.loads((p.parent/'../barber_regulars/regulars.json').read_text(encoding='utf8'))
tiles=np.zeros((17*64,512,3),np.uint8)
for i,e in enumerate(roster+[{'lettering':'C. RUDD'}]):
 owner=e['lettering']
 a=draw('nameguide',512,64)
 rng=np.random.default_rng(90+i)
 a+=rng.normal(size=(64,512,1))*6+rng.normal(size=(64,1,1))*8
 tiles[i*64:i*64+64]=np.clip(a,4,255)
Image.fromarray(tiles).save(p.parent/'demo/pencil.png')
