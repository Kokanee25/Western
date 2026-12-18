from pieces import *
from lettering import draw,labels
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree
from PIL import Image
sat=lambda x:np.clip(x,0,1)
def mix(a,b,k):return a+(np.array(b)-a)*np.asarray(k)[...,None]
def make_images(dest,mapping):
 al=np.full((g.res,g.res,3),[77,56,44],np.uint8)
 orm=np.full_like(al,[255,135,0])
 for i,(w,h,key,wt) in enumerate(charts):
  rng=np.random.default_rng(1882+i+sum(map(ord,g.asset)))
  part,ctr,param=info[i];band=param is not None
  x0,y0,W,H,rot=mapping[i]
  if rot:W,H=H,W
  iy,ix=np.mgrid[-4:H+4,-4:W+4].astype('f')+.5
  u=ix/W;v=1-iy/H;x=u*w;y=v*h
  dx=np.minimum(x,w-x);dy=np.minimum(y,h-y);edge=dy if band else np.minimum(dx,dy)
  U=u-.5;T=v-.5;rad=np.hypot(U,T);angle=np.arctan2(T,U)
  def noise(a,b=None):
   if b==None:b=a
   nw=min(W,max(3,int(w/a)));nh=min(H,max(3,int(h/b)))
   return map_coordinates(rng.standard_normal((nh,nw)).astype('f'),[v*nh,u*nw],mode='grid-wrap',order=1)
  grit=rng.standard_normal(u.shape).astype('f')
  scale=min(1,max(.09,(w+h)/400))
  broad=noise(scale*85);mid=noise(scale*23);fleck=noise(scale*4);fine=noise(scale*1.3)
  streak=noise(3*scale,68*scale)
  aging=.57*mid+.45*fleck+.39*fine+.23*grit
  loss=sat(aging*1.12-1.02)
  rub=sat((3*scale-edge+fleck*.8*scale)/(2.7*scale))*sat(.36+aging*.56)
  def color(c,amount=1):
   return np.array(c)+(broad*6+mid*4+fleck*4+fine*3+grit*3)[...,None]*amount
  def bandline(z,a):return np.exp(-((v-z)/a)**2)
  rough=128+aging*13+grit*5
  metal=0*grit
  if key in ('pine','wetpine','damp','walnut','tubpine','wetwood','wetwalnut','trim','rim','panel','star','shelfedge','leg','stave','endgrain'):
   pale=key in ('pine','wetpine','tubpine','rim','stave','endgrain','damp')
   vertical=key in ('leg','stave','panel','wetwalnut') or (key=='walnut' and h>w*1.2)
   if key=='panel' and w>h:vertical=False
   def grain(a,b):return noise(a*scale,b*scale) if vertical else noise(b*scale,a*scale)
   X=x if vertical else y;L=y if vertical else x
   warp=grain(43,142)*7+grain(17,80)*1.6+grain(5,27)*.32
   if not band and key in ('panel','tubpine','pine','wetwalnut','walnut'):
    X=np.abs(X-(w if vertical else h)*.53)+.00013*(L-93)**2
   phase=(X/scale+warp)*(.78 if pale else .62)
   growth=(.5+.5*np.sin(phase))**6
   rgb=color(([122,86,53] if key!='damp' else [86,61,40]) if pale else ([73,45,31] if key in ('leg','trim') else [87,56,37]),.74)
   rgb+=(grain(3,82)*7+grain(12,118)*6-13*growth+5*np.cos(phase*.4))[...,None]*[1,.8,.6]
   rough+=growth*15-12
   if key in ('wetwalnut','wetwood','rim','tubpine','stave','damp','wetpine'):
    damp=sat(.33+mid*.16+broad*.17)*sat(.9-edge/(scale*36))
    if key in ('wetwalnut','wetwood','stave') or (key=='tubpine' and (ctr[1]<105 or ctr[1]>350)):
     damp+=sat(.7-v*3.1+mid*.10)*.73
    if key=='rim':damp+=sat(.27+broad*.21)
    rgb=mix(rgb,[54,36,23],sat(damp));rough+=damp*32
   if key=='stave' and band:
    for z in [52,215,442,696,948,1141]:
     distance=z-y
     rust=sat(.5+streak*.39+aging*.16)*sat(1-abs(distance-17)/36)+sat(streak*.83+mid*.23-.48)*sat(1-abs(distance-51)/93)*sat(distance)
     rgb=mix(rgb,[76,40,20],sat(rust))
    scale_line=bandline(.912,.009)*sat(.6+.45*aging)*sat((u-.51)*31)
    rgb=mix(rgb,[199,175,135],scale_line)
   if key in ('panel','star','trim','leg'):
    motif=sat(1.8-abs(edge-6))
    if key=='panel':
     motif+=sat(1.8-abs(edge-10))
     motif+=sat(1.65-abs((abs(U)+abs(T)-.237)*min(w,h)))
     motif+=sat((.067-np.minimum(abs(U)*.31+abs(T),abs(T)*.31+abs(U)))*190)
    if key=='star':motif=sat((.29+.11*np.cos(angle*8)-rad)*50)+sat((.042-abs(rad-.44))*40)
    rgb=mix(rgb,[155,113,64],sat(motif)*sat(.48+aging*.24))
   if key=='shelfedge':rub+=sat(.34+.32*mid+.23*fleck)*sat(1-dy/6)
   if (key in ('leg','damp','wetwalnut') or ctr[1]<145) and min(w,h)>30:
    for k in range(9):
     p,q=rng.random(2)
     scratch=((u-p)/rng.uniform(.017,.16))**2+((y-q*h+(x-p*w)*rng.uniform(-.54,.54)+fleck*.37)/(.87*scale))**2
     rub+=sat(1-scratch)*.69
   rgb=mix(rgb,[155,109,71],sat(rub)*.82);rough+=rub*23
  elif key in ('iron','dark','flue','dooriron','soot','pipe','hoop','zinc','zincband','tin'):
   if key in ('zinc','tin','zincband'):
    rgb=color([137,142,139] if key=='zinc' else [115,119,114])
    if max(w,h)>80:
     coords=np.stack([x+fleck*.65,y+fine*.55],-1)
     pts=rng.uniform([0,0],[w,h],(min(25000,int(w*h/116)+15),2))
     ids=cKDTree(pts).query(coords)[1]
     rgb+=(rng.normal(0,9,len(pts))[ids]+fine*3+streak*2.7)[...,None]
    lime=sat(streak*.36+mid*.22+aging*.2-.28)*sat(.55+mid*.28)
    rgb=mix(rgb,[209,202,173],lime*.58);rough+=lime*50;metal[:]=185
   else:
    rgb=color([27,25,22] if key in ('dark','soot','flue') else [56,54,49])
    metal[:]=167;rough+=23
    rust=sat(aging*.7+broad*.24+rub*.91-.48)
    if key=='hoop':rust+=sat(.2+mid*.22)
    if key=='dark':rgb*=.35;rust*=.06
    if key=='soot':rgb*=.72
    rgb=mix(rgb,[122,59,29],sat(rust)*.79)
    metal*=1-sat(rust);rough+=rust*46
    rgb=mix(rgb,[119,105,81],rub*.43)
    if key=='dooriron':
     pattern=sat(2-abs(edge-7))+sat(2-abs(edge-12))
     rgb=mix(rgb,[119,98,72],sat(pattern)*.75)
  elif key=='damper':
   rgb=color([66,59,51]);metal[:]=165
   slot=sat((.104-abs(rad-.32))*75)*sat(np.sin(angle*7)*6)
   rgb=mix(rgb,[16,13,11],slot)
  elif key in ('brass','tread','nickel','steel','spine'):
   nickel=key in ('nickel','steel','spine')
   rgb=color(([190,193,190] if nickel else [182,128,58]),.6)
   metal[:]=244;rough=73+mid*9+fine*5+grit*5
   if key in ('steel','spine'):
    rgb+=noise(.024,5)[...,None]*4
    rough-=24
    if key=='spine' and band:rgb*=1-.28*(np.sin(y*6)>0)[...,None]*sat((.53-v)*21)[...,None]
   elif key=='tread':
    scuff=sat(np.exp(-((abs(U)-.246)/.19)**2-(T/.46)**2)+.18*aging)
    rgb=mix(rgb,[228,175,83],scuff)
    rgb*=1-.26*sat(np.sin(x*.65+y*.9)*np.sin(x*.65-y*.9)*6)[...,None]*(1-.63*scuff)[...,None]
    rough+=58-68*scuff
   else:
    oxide=sat(.17+mid*.15+broad*.09+aging*.21+rub*.39)
    rgb=mix(rgb,[147,97,43] if nickel else [62,49,30],oxide)
    rough+=oxide*103
  elif key in ('copper','cufloor','dullcu'):
   rgb=color([156,86,56],1.29);metal[:]=211
   pits=sat(.15+aging*.35+broad*.29)
   if key=='copper':
    seam=sum(bandline(z,.01) for z in param[[2,6,11,13]])
    pits+=seam*sat(.91+aging*.35)
    bright=bandline(param[8],.038)
    rgb=mix(rgb,[216,140,91],bright*.82)
    rough-=bright*47
   if key=='cufloor':
    scrub=sat(.88-2.9*rad+aging*.14)
    rgb=mix(rgb,[213,131,84],scrub)
    rough-=scrub*37;pits+=sat(.57-edge/28)
   rgb=mix(rgb,[65,42,30],sat(pits)*.72)
   green=sat(pits*1.27+fleck*.23-.73)
   rgb=mix(rgb,[65,112,90],green*.82);metal-=green*121;rough+=green*56
  elif key in ('slab','splash','bowl','white','china','soap'):
   rgb=color([196,194,186] if key in ('slab','splash','bowl') else [218,213,202],.55);rough=77+aging*7
   if key in ('slab','splash'):
    for m in [-1,1]:
     vein=abs((x*.31*m+y*.64+mid*3+broad*15+fleck*.94+78*m)%181-91)
     rgb=mix(rgb,[92,101,106],(.38*np.exp(-vein/2.8)+.13*np.exp(-vein/13))*sat(.48+mid*.25))
    rough+=34
    stain=sat(.4+mid*.27)*sat(1-edge/48)
    if key=='slab' and band:
     stain+=bandline(param[4],.077)*sat(.43+aging*.28)
     for a in (.18,.51,.74):
      ringmark=np.hypot((u-a)*w,(v-.48)*h)
      stain+=np.exp(-((ringmark-28)/2.9)**2)*sat(.34+mid*.18)
    rgb=mix(rgb,[136,125,111],sat(stain)*.77)
   if key=='bowl' and band:
    rgb=mix(rgb,[139,119,85],bandline(.96,.049)*sat(.56+.28*mid)+bandline(.722,.015)*sat(.28+mid*.12))
   if key=='soap':rgb=color([198,177,129],.67);rough+=44
   if key=='china' and band:
    p=rng.uniform([0,0],[w,h],(1125,2))
    dd=cKDTree(p).query(np.stack([x+mid*.64+fleck*.16,y+broad*.6+fine*.12],-1),k=2)[0]
    rgb=mix(rgb,[127,109,82],sat(1-(dd[:,:,1]-dd[:,:,0])*2.9)*.33)
    side=(u-.75)*w;up=(v-.24)*h
    ellipse=np.hypot(side/34,up/19)
    gold=sat((.054-abs(ellipse-1))*70)+sat((.027-abs(ellipse-1.12))*85)
    gold+=bandline(param[10],.009)+bandline(param[9]-.021,.0037)+bandline(param[6],.005)+bandline(param[3],.005)
    gold+=sat(1.4-abs(abs(side)-44)-abs(up)*.25)*sat(11-abs(up))
    gold=sat(gold)*sat(.85+aging*.28)
    rgb=mix(rgb,[175,124,47],gold);metal+=gold*190
    rgb=mix(rgb,[186,157,107],bandline(.83,.019)*sat(.47+.32*aging))
  elif key in ('plush','seatpad','backpad','armpad','oilpad'):
   rgb=color([97,19,28],.60);rough=190+grit*12
   rgb+=((np.sin(x*4.3)+np.sin(y*4))*3.4+grit*6)[...,None]
   wear=sat(.18+mid*.23+fleck*.25)*sat(1-edge/20)
   if key=='seatpad':wear+=sat(.56-v*2.9+aging*.16)*sat(1.47-abs(U)*3.0)
   if key=='armpad':wear+=sat(.67-v*1.75+aging*.16)*sat(1.3-abs(U)*2.0)
   if key=='oilpad':
    oil=np.exp(-((np.hypot(U*1.45,T)-.32)/.155)**2)*sat(.8+mid*.23)
    rgb=mix(rgb,[42,16,18],oil);rough-=oil*101
   if key=='backpad':
    diamond=(np.abs((u*4+v*4)%1-.5)+np.abs((u*4-v*4)%1-.5))
    rgb=mix(rgb,[58,14,18],np.exp(-diamond*11))
   if band:
    wear+=sat(.42+.15*mid+.14*fleck)*sat((v-.43)*2)*np.exp(-((u-.10)/.18)**2)
   rgb=mix(rgb,[154,74,57],sat(wear)*.71);rough-=sat(wear)*55
  elif key in ('leather','canvas','grip','horn','schist','plug'):
   rgb=color({'leather':[99,51,28],'canvas':[181,159,122],'grip':[82,40,22],'horn':[55,38,25],'schist':[76,99,80],'plug':[52,35,22]}[key])
   if key=='canvas':
    rgb+=(np.sin(x*8)+np.sin(y*7.4))[...,None]*10;rough+=65
   if key=='leather':
    worn=sat(1-abs(T)*2.28+mid*.11)
    rgb=mix(rgb,[43,24,17],worn*.87);rough-=worn*86
    if band:rgb=mix(rgb,[177,119,66],sat((.021-abs((u%.5)-.026))/.011)*.74)
   if key=='horn':
    rgb+=streak[...,None]*8
    rgb=mix(rgb,[140,100,58],sat(broad*.47+streak*.21-.18)*.69)
    rough-=54
   if key=='schist':
    rgb+=streak[...,None]*4
    rgb=mix(rgb,[51,70,55],sat(1-abs(T)*2.4)*.61);rough-=24
   if key in ('schist','horn','leather','grip'):
    for a in range(14):
     p,q=rng.random(2)
     scratch=np.exp(-((x-p*w+(y-q*h)*rng.uniform(-.7,.7))/.14)**2-((v-q)/.076)**2)
     rgb=mix(rgb,[191,157,111],scratch*.37)
  elif key in labels or key.startswith('label_'):
   printmap=draw(key,W,H)
   page=np.full((H,W,3),[211,191,148],dtype='f')
   page[:,:printmap.shape[1]]=printmap
   rgb=np.pad(page,((4,4),(4,4),(0,0)),mode='edge').astype(float)
   rgb+=((broad*2.3+mid*2.2+fleck*1.9+grit*1.7))[...,None]
   rough=165+aging*12
   if key in ('dime','engrave_a','engrave_b','seated','seal','gauge','vent','foundry','patent'):
    metal[:]=219;rough=92+aging*16+loss*45
   if key in ('rose','number1','number2','rudd'):
    rough=76+grit*7
    if key=='rudd':
     rgb=mix(rgb,[151,117,79],np.exp(-((v-.143)/.022)**2)*sat(.47+aging*.3))
     rgb=mix(rgb,[222,212,187],loss*.78)
     rgb=mix(rgb,[130,103,72],sat(aging*.85-.74)*.25)
   if key.startswith('label_') or key in ('ledger_l','ledger_r','miracle','ticket','receipt','photo'):
    rgb=mix(rgb,[131,90,47],sat(1-edge/5)*sat(.25+aging*.16)+loss*.18)
   if key=='caseprint':metal[:]=0;rough+=33
  elif key in ('aqua','green','amber','inkglass','ink','cork','parch','bone','ebony','bristles','badger','tips','alum','linen','velvet','pages','porcelain','reed','gold','enamel','web','scar','hair'):
   base={'aqua':[78,139,136],'green':[41,81,63],'amber':[133,67,30],'inkglass':[36,56,61],'ink':[21,21,26],'cork':[154,103,61],'parch':[205,183,136],'bone':[206,184,135],'ebony':[36,26,19],'bristles':[143,102,68],'badger':[92,67,50],'tips':[194,170,126],'alum':[193,202,193],'linen':[219,211,190],'velvet':[88,21,36],'pages':[198,177,134],'porcelain':[220,213,193],'reed':[141,133,119],'gold':[214,157,73],'enamel':[214,211,187],'web':[114,56,43],'scar':[158,98,44],'hair':[46,31,20]}
   rgb=color(base[key],.68)
   if key in ('aqua','green','amber','inkglass','ink'):
    rough=38+aging*8;metal[:]=38
    rgb+=streak[...,None]*3
    if band and key in ('aqua','green','amber'):
     rgb=mix(rgb,np.array(base[key])*.71,sat(.72-v*1.8+mid*.03))
     rough+=sat(1-abs(v-.04)*35)*21
   if key in ('bristles','badger','tips'):
    strand=noise(.35,48)+noise(1.1,76)
    if key=='badger' and band:
     rgb=mix(rgb,[43,28,18],sat(1-abs(v-.41)*6+strand*.14))
     rgb=mix(rgb,[207,187,146],sat((v-.54)*4+strand*.10))
    if key=='bristles':rgb*=1+T[...,None]*.37
    rgb+=strand[...,None]*16;rough+=63
   if key in ('web','linen','velvet','pages'):
    rgb+=(np.sin(x*7)+np.sin(y*8.2)+grit)[...,None]*4.1
    rough+=66
    if key=='linen' and not band:
     bars=np.exp(-((dx-9)/1.8)**2)+np.exp(-((dx-13)/.85)**2)
     rgb=mix(rgb,[70,88,97],bars*.77)
    if key=='web':rgb=mix(rgb,[212,172,108],sat(.9-abs(dx-3)*.84))
    if key=='pages':rgb+=noise(46,.41)[...,None]*6
   if key=='alum':
    rgb+=noise(.6)[...,None]*10;rough-=42
    rgb=mix(rgb,[232,231,199],sat(1-edge/6)*.75)
   if key=='cork':rgb=mix(rgb,[63,40,21],sat(noise(1.4)*.68-.59))
   if key in ('reed','gold','scar'):
    metal[:]=231;rough-=48
    if key=='reed':rgb+=np.sin(690*u)[...,None]*24
    if key=='scar':
     for j in range(11):
      a,b=rng.random(2);scr=np.exp(-((x-a*w+(y-b*h)*.36)/.17)**2-((v-b)/.17)**2)
      rgb=mix(rgb,[228,174,86],scr);rough-=scr*40
   if key in ('ebony','bone','porcelain','enamel'):
    rough-=55
    if key=='bone':rgb+=streak[...,None]*6
    if key=='porcelain' and band:rgb=mix(rgb,[176,122,45],bandline(.73,.029))
    if key=='enamel':rgb=mix(rgb,[65,56,45],rub*.82)
  else:raise ValueError(key)
  ormchart=np.stack([255-grit*0,rough,metal],-1)
  if rot:
   rgb=rgb[::-1].transpose(1,0,2);ormchart=ormchart[::-1].transpose(1,0,2);W,H=H,W
  reg=np.s_[y0-4:y0+H+4,x0-4:x0+W+4]
  al[reg]=np.clip(np.round(rgb/5)*5,3,249)
  orm[reg]=np.clip(np.round(ormchart/12)*12,0,255)
 for img,tag in [(al,'albedo'),(orm,'orm')]:Image.fromarray(img).save(dest/(g.asset+'_'+tag+'.png'),compress_level=6)
