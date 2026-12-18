from pathlib import Path
from PIL import Image
import numpy as np
from scipy.spatial import cKDTree
from scipy.ndimage import map_coordinates
from enamel import face
import json
root=Path(__file__).resolve().parents[1]
faces=json.loads((root/'regulars.json').read_text(encoding='utf8'))
dest=root/'repaint'
dest.mkdir(exist_ok=True)
mapping={0:(6,678,534,340,False),1:(548,814,145,145,False),2:(701,814,131,131,False),3:(548,678,252,88,True),4:(550,776,29,29,False),5:(589,776,29,29,False),6:(808,678,206,82,False),7:(841,814,160,157,False),8:(706,954,60,60,False)}
sat=lambda v:np.clip(v,0,1)
def mix(a,b,m):return a+(np.array(b)-a)*sat(m)[...,None]
def finish():
 al=np.zeros((1024,1024,3),np.uint8)+[220,205,180]; orm=np.full_like(al,[255,96,0])
 def glaze(rgb,metal,n):
  height,width=metal.shape
  iy,ix=np.mgrid[:height,:width]
  rng=np.random.default_rng(1879+n*37)
  def noise(l):
   return map_coordinates(rng.standard_normal((int(height/l)+3,int(width/l)+3)),[iy/l,ix/l],order=1)
  a,b,c,z=noise(49),noise(13),noise(3),noise(1)
  pts=rng.random((max(15,int(width*height/320)),2))*[width,height]
  dd=cKDTree(pts).query(np.stack((ix+b*1.9+c*.45,iy+a*3+c*.65),-1),k=2)[0]
  lines=sat(1.0-(dd[:,:,1]-dd[:,:,0])*1.32)
  wear=sat(.4*b+.35*c+.38*z-.71+n%4*.06)*metal/255
  rgb=mix(rgb,[211,191,156],wear*.78)
  rgb+=((a*2.8+b*1.8+c*1.5+z*2.7)-lines*16)[...,None]
  metal*=1-wear
  rough=76+b*8+c*4+z*5+lines*19+metal*.05+wear*57
  return rgb,np.stack([metal*0+255,rough,metal],-1)
 for p in faces:
  n=p['tile'];col,row=n%4,n//4
  a,b=glaze(*face(p),n)
  x,y=col*256,row*168
  al[y:y+168,x:x+256]=a;orm[y:y+168,x:x+256]=b
 for i,(x,y,W,H,rot) in mapping.items():
  if rot:W,H=H,W
  iy,ix=np.mgrid[-4:H+4,-4:W+4].astype('f')+.5
  u,v=ix/W,1-iy/H
  rgb=np.full((*v.shape,3),[230.,215.,187.]);metal=v*0
  if i==0:
   ofs=np.array([0.0, 0.0192556860975018, 0.03136420347695787, 0.051208694513992285, 0.06351572540817473, 0.07908302495204482, 0.12206963583322974, 0.1739930560582152, 0.23607955692597785, 0.35169361568281493, 0.467307674439652, 0.5067093983443393, 0.5232210129526884, 0.5406257829557859, 0.549223105132023, 0.5596659671338814, 0.5691351857702196, 0.6076976523223903, 0.8609050553852807, 0.9236588460691063, 0.9703607447007166, 1.0])
   def band(c,w):return sat(1.3-(abs(v-c)-w)*H)
   gilt=band(ofs[11]+.004,.005)+band(ofs[12]+.008,.0015)+band(ofs[3]-.012,.004)+band(ofs[6]-.015,.0024)+band(ofs[10]+.008,.001)
   rgb=mix(rgb,[83,64,40],band(ofs[11]+.004,.007))
   rgb=mix(rgb,[171,119,49],gilt);metal+=192*sat(gilt)
   rgb=mix(rgb,[152,121,84],sat(1-abs(v-.85)*40)*(.25+.15*np.sin(47*u)))
   rgb=mix(rgb,[150,115,80],sat(.93-v*42)*.65)
   for j in [-1,1]:
    arc=((u-.75)*360+180)%360-180
    ang=np.radians((arc*j-105)*4)
    stripe=sat((1-np.abs((v-.275)*H-15*np.sin(ang))*.65))*sat((j*arc-74)*.5)*sat((134-j*arc)*.45)
    stripe+=sat(1-np.abs(np.hypot((j*arc-105)*1.5,(v-.275)*H)-12)*.7)
    rgb=mix(rgb,[180,133,63],stripe);metal+=156*stripe
  if i==3:
   band=sat((.08-abs(u-.5))*30)*sat((.465-abs(v-.5))*70)
   rgb=mix(rgb,[169,111,43],band);metal=band*164
  rgb,packed=glaze(rgb,metal,i+30)
  if i>=6:
   rgb=rgb*[.89,.82,.69];packed[...,1]+=48
  if rot:
   rgb=rgb[::-1].transpose(1,0,2);packed=packed[::-1].transpose(1,0,2);W,H=H,W
  al[y-4:y+H+4,x-4:x+W+4]=rgb
  orm[y-4:y+H+4,x-4:x+W+4]=packed
 for name,arr in [('albedo',al),('orm',orm)]:
  Image.fromarray(np.clip(arr,0,255).astype('uint8')).save(dest/('shaving_mug_'+name+'.png'),compress_level=9)
finish()
