from forge import *
import forge as g
registry={}
def asset(name,kind='small'):
 def wrap(f):
  def create():
   job(name,1024,kind=='furniture')
   f()
   if name!='copper_rivets':
    v=np.vstack([d[0] for d in data.values()])
    shift=-(v.min(0)+v.max(0))/2
    if name in ('hair_clipping','bath_notice','bath_number_1','bath_number_2','enamel_hook','privacy_bolt','braces','chair_fittings','heater_badge','damper_wheel','pencil_names','brass_nail'):
     shift[2]=-v[:,2].min()
    else:shift[1]=-v[:,1].min()
    for k,d in data.items():
     d[0]=[a+shift for a in d[0]]
     if np.linalg.norm(pivot[k])>0:pivot[k]+=shift
  create.__name__=name
  registry[name]=(create,kind)
  return create
 return wrap
def pin(p,d=Z,r=2.2,mat='brass',n=10):
 turn(p,[(-.4*r,.9*r),(0,r),(.29*r,.86*r),(.41*r,.57*r)] if not g.lod else [(-.25*r,r),(.34*r,.82*r)],mat,d,n)
def paper(name,w,h,design,t=.75,wall=False):
 begin(name)
 cols,rows=17,10
 ids=[]
 for side in [0,1]:
  grid=[]
  ch=chart(w,h,(design,3.3) if side else ('parch',.68))
  info[ch]=(name,V([0,0,0]),None)
  for j in range(rows+1):
   row=[]
   for i in range(cols+1):
    u=i/cols;v=j/rows
    x=(u-.5)*w;y=(v-.5)*h
    bend=.24*(1-cos(u*4*pi))*sin(v*pi)**2+1.8*u**10*v**8+.8*(1-u)**13*(1-v)**7
    y+=sin(u*39)*.36 if wall else 0
    z=bend+t*side
    row.append(vert(V([x,y,z] if wall else [x,z,-y])))
   grid.append(row)
  ids.append(grid)
  for j in range(rows):
   for i in range(cols):
    pts=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)][::1 if side else -1]
    face([grid[b][a] for a,b in pts],[(a/cols,b/rows) for a,b in pts],ch,True)
 edge=[(x,0) for x in range(cols)]+[(cols,y) for y in range(rows)]+[(x,rows) for x in range(cols,0,-1)]+[(0,y) for y in range(rows,0,-1)]
 n=len(edge)
 ch=chart(2*w+2*h,t,('parch',.25));info[ch]=(name,V([0,0,0]),None)
 for i,(x,y) in enumerate(edge):
  a,b=edge[(i+1)%n]
  face([ids[0][y][x],ids[0][b][a],ids[1][b][a],ids[1][y][x]],[(i/n,0),((i+1)/n,0),((i+1)/n,1),(i/n,1)],ch)


def flask(name,m,r,h):
 @asset(name,'counter')
 def make():
  begin('bottle')
  prof=[(0,.82),(2,.95),(5,1),(h*.66,1),(h*.704,.975),(h*.75,.87),(h*.80,.47),(h*.825,.365),(h-15,.355),(h-13,.436),(h-6,.425),(h-4,.37),(h-4,.252),(h*.82,.25),(h*.775,.43),(h*.725,.79),(h*.68,.91),(8,.91),(7,.83)]
  turn((0,0,0),[(z,r*q) for z,q in prof],(m,.71),Y,28,caps=[m,m])
  begin('stopper')
  turn((0,0,0),[(h-21,.24*r),(h-4,.255*r),(h-3,.33*r),(h+6,.34*r),(h+8,.30*r)],'cork',Y,14)
  begin('spout')
  turn((0,0,0),[(h+6,8),(h+9,9),(h+11,6),(h+13,4),(h+21,3),(h+23,4),(h+25,3.7)],'brass',Y,14,caps=['brass','dark'])
  begin('label')
  # A separate thin curved paper wrapper. Profiles ordered in XZ, extruded upwards.
  theta=np.linspace(-1.19,1.19,17)
  shape=V([(R*sin(a),-R*cos(a)) for R,angles in [(r+.46,theta),(r+.04,theta[::-1])] for a in angles])
  loft((0,0,0),[(h*.115,shape),(h*.616,shape)],('label_'+name,3.0),Y,caps=['parch','parch'],sm=True)
for vals in [('bay_rum','aqua',31,146),('hair_oil','amber',26,120),('hair_tonic','green',30,149),('florida_water','aqua',29,153)]:flask(*vals)
@asset('shears')
def shears():
 for s,nm in [(-1,'blade_l'),(1,'blade_r')]:
  y=3.6+s*1.02
  begin(nm,'',(-8,y,0))
  shape=V([(-10,-5),(12,-4),(77,1.8),(99,5.2),(101,6.4),(99,7.1),(12,5.8),(-10,4.6)])
  shape[:,1]*=s
  if s<0:shape=shape[::-1]
  loft((0,y,0),[(h,(shape-[4,0])*[k,k]+[4,0]) for h,k in [(-.97,.97),(-.5,1),(.38,1),(.98,.979)]],'steel',Y)
  pipe([(-8,y,0),(-23,y,s*2),(-47,3.5,s*8),(-66,3.5,s*14),(-74,3.5,s*17)],2.56,'nickel',10)
  tor((-84.5,3.5,s*18),14.6,3.5,'dark',Y,22,7,.81)
  if s<0:pipe([(-97,3.5,-20),(-103,3.5,-24),(-110,3.5,-25),(-113,3.5,-24)],2.1,'dark',8)
 begin('pivot')
 rod((-8,1,0),(-8,6,0),3.8,'steel',14,.55)
 pin((-8,6,0),Y,4.3,'brass')
 box((-8,7.77,0),(5.6,.17,.74),'dark',0)
def comb(name,L,H,N):
 @asset(name)
 def make():
  begin('comb')
  box((0,2,-H/2+4),(L,4,8),'horn',.9,Y,rad=3,n=4)
  pitch=(L-6)/N
  for i in range(N):
   x=-L/2+3+(i+.5)*pitch
   base=pitch*.73
   loft((x,2,-H/2+7),[(0,rect(base,2.6)),(H-10,rect(base*.61,1.65)),(H-7,rect(.48,.55))],'horn',Z)
  for s in [-1,1]:box((s*(L/2-1.6),2,0),(3,3.4,H),'horn',.61,Y,n=2)
comb('cutting_comb',172,32,56)
comb('pocket_comb',86,28,42)
@asset('lather_brush')
def lather():
 begin('bone')
 turn((0,0,0),[(0,10),(1.3,11.2),(4,11.1),(6,9),(8,10),(11,9.6),(21,7.8),(29,8.3),(33,10.7),(36,10.7),(39,10)],'bone',Y,20)
 begin('ferrule')
 turn((0,0,0),[(35,10.8),(37,11),(39,10.7),(43,10.7),(44,11.7),(45,11.4)],'nickel',Y,20)
 begin('badger')
 turn((0,0,0),[(44,10.4),(50,10.8),(64,15.5),(74,17.6),(81,15.2),(86,11.2),(89,4.8)],('badger',2),Y,32,caps=['tips','tips'])
@asset('neck_duster')
def duster():
 begin('grip','Y')
 turn((0,0,0),[(0,16),(2,18),(6,18),(9,15),(18,12),(37,10),(49,14),(55,21),(58,22),(62,20)],'ebony',Y,18)
 begin('collar')
 turn((0,0,0),[(58,21),(60,23),(62,22),(71,22),(73,23),(75,22)],'brass',Y,18)
 begin('horsehair')
 loft((0,0,0),[(y,ring(30)*[w,d]) for y,w,d in [(74,21,21),(82,22,20),(114,40,27),(142,52,30),(150,47,25),(152.4,37,17)]],('bristles',2.5),Y,sm=True,caps=['tips','tips'])
@asset('hair_brush','counter')
def brush():
 begin('back','X')
 loft((0,0,0),[(y,rect(105-2*s,54-2*s,23-s,6)+[23,0]) for y,s in [(0,4),(3,0),(14,0),(17,2)]],'walnut',Y)
 loft((0,8,0),[(x,ring(12)*[w,h]) for x,w,h in [(-76.9,5,4),(-74,10,6),(-68,12,7),(-58,11,7),(-40,9,6),(-22,13,6)]],'walnut',X,sm=True)
 begin('bristles')
 for x in range(-4,5):
  for z in range(-2,3):
   if abs(x)==4 and abs(z)==2:continue
   turn((23+10*x,16,z*9),[(0,3.05),(19+(2-abs(z))*.65,4.35)],'bristles',Y,9,caps=['tips','tips'])
@asset('shaving_soap')
def soap():
 begin('cake')
 turn((0,0,0),[(0,30),(2,34),(5,36),(20,36),(24,33),(25,30),(24,28),(24.7,24)],'soap',Y,36,caps=['soap',('soapstamp',2.2)])
@asset('alum_block')
def alum():
 begin('alum')
 box((0,14,0),(63,28,38),'alum',3,Y,n=10)
 begin('sleeve')
 loft((0,14,0),[(x,rect(39,29,4,4)) for x in (-31,-5)],'parch',X)
 box((-18,28.76,0),(25,.5,31),'parch',.07,Y,front=('alumlabel',6),n=2)
@asset('folded_towels','counter')
def towels():
 for i in range(3):
  begin('towel_'+str(i+1))
  for j in range(3):
   x=4*sin(i*3+j);z=3*cos(i+j*2)
   rows=[]
   for y,b in [(0,5),(2,1),(4,0),(7,1),(9,5)]:
    rr=rect(203-2*b,189-2*b,12-b,4)
    q=np.stack([rr[:,0]+x,9*j+28*i+y+1.1+np.sin(rr[:,0]*.064+j)*.83,-rr[:,1]+z],-1)
    rows.append(q)
   shell(rows,'linen',True,caps=['linen','linen'])
@asset('inkpot')
def ink():
 begin('inkpot')
 loft((0,0,0),[(y,rect(w,w,min(9,w*.21),4)) for y,w in [(0,42),(3,48),(25,43),(30,36),(32,23),(36,21),(38,24),(40,24),(40,15),(34,13),(28,16),(23,33),(7,37)]],'inkglass',Y)
 begin('ink')
 rod((0,16,0),(0,25,0),12,'ink',18)
@asset('dip_pen')
def pen():
 begin('shaft','X')
 turn((0,4,0),[(-78,1),(-77,2),(-71,2.4),(22,3.4),(36,4),(47,4),(50,3.6)],'walnut',X,20)
 begin('collar')
 turn((0,4,0),[(45,3.9),(47,4),(57,4),(59,3.5)],'brass',X,18)
 begin('nib')
 loft((0,4,0),[(x,rect(w,h,.24)) for x,w,h in [(56,5,2),(65,7,1.4),(68,5,1),(77,.55,.5)]],'steel',X)
 rod((67,4,0),(67,4.88,0),1,'ink',10)
 box((72,4.48,0),(9,.12,.25),'ink',0)
@asset('appointment_book','counter')
def ledger():
 begin('cover')
 box((0,2.5,0),(206,5,141),'leather',1.25,Y,rad=5,n=4)
 for s in (-1,1):
  begin('leaves_'+('l' if s<0 else 'r'))
  box((51*s,11.2,0),(99,13,137),'pages',2,Y,rad=4,n=6)
  for j in range(3):box((51*s,17.75+j*.59,1.1-j*.5),(99, .58,136-j*.5),('parch',.39),.08,Y,front=(('ledger_l' if s<0 else 'ledger_r'),5) if j==2 else 'parch',n=2)
 begin('marker')
 box((1.1,19.4,6.7),(4,.55,150),'velvet',.13,Y,n=2)
 begin('pencil','X')
 turn((0,22.3,48),[(-39,2.7),(34,2.7),(42,1),(43,.26)],'pine',X,8)
def slip(n,style,W,H):
 @asset(n)
 def f():
  paper('paper',W,H,style,.55)
slip('bath_receipt','receipt',96,56)
slip('shave_ticket','ticket',67,37)
@asset('wedding_band')
def band():
 begin('band')
 turn((0,0,0),[(0,9.4),(0,10.15),(.4,10.8),(1.5,11),(2.5,11),(3.6,10.8),(4,10.15),(4,9.4),(3.6,9.15),(.4,9.15)],'gold',Y,42,loop=True)
@asset('ring_saucer')
def saucer():
 begin('dish')
 turn((0,0,0),[(0,26),(0,31),(3,31),(5,37),(12,45),(14,46),(15.7,44.5),(15,43),(10,39),(5,28),(4.7,20)],'porcelain',Y,38,caps=['white',('rose',2.5)])
@asset('dime')
def dime():
 begin('coin')
 turn((0,0,0),[(0,8.6),(.1,8.95),(.25,8.95),(1.15,8.95),(1.29,8.93),(1.34,8.6),(1.22,8.2)],'reed',Y,44,caps=[('seated',3.6),('dime',3.6)])
def portrait():
 begin('back','X')
 box((0,85.55,1.75),(113,171.1,3.5),'walnut',.7,n=2)
 begin('card')
 box((0,85.55,4.2),(107.95,165.1,1.45),('parch',.24),.31,front=('photo',5.5),n=2)
 for s in (-1,1):
  begin('stile_'+('l' if s<0 else 'r'),'Y')
  box((s*55.5,85.55,5),(6,171.1,7),'leg',1.1,n=2)
  begin('rail_'+('b' if s<0 else 't'),'X')
  box((0,85.55+s*82.55,5),(105,6,7),'leg',1,n=2)
 begin('stand','Y')
 beam((0,101,-.7),(0,1.5,-54),25,4,'walnut',.8)
 # Centre the freestanding card on its foot.
 for part in data.values():
  for p in part[0]:p[2]+=23
# Wait for Cash and the finished shop before building the cabinet card.
if (g.here / 'opening_day_game.png').is_file():
 asset('opening_day')(portrait)
@asset('hair_clipping')
def clipping():
 paper('clipping',116,154,'miracle',.7,True)
 begin('pin')
 pin((0,71,.7),Z,3.8,'brass',20)
@asset('bath_notice')
def notice():
 begin('board','X')
 box((0,0,7),(406.4,279.4,14),('pine',.43),1.8,front=('notice',3.9),n=3)
 for k,x,y in [(1,-190,-125),(2,190,-125),(3,-190,125),(4,190,125)]:
  begin('nail_'+str(k))
  pin((x,y,14),Z,3.4,'iron',17)
for number in (1,2):
 @asset('bath_number_'+str(number))
 def num(n=number):
  begin('enamel')
  turn((0,0,0),[(0,47),(1,50),(4,51),(6,50),(7,48),(7.3,46.6),(7.1,44)],'white',Z,32,caps=['white',('number'+str(n),3.7)])
  for i in [-1,1]:
   begin('stud_'+('l' if i==-1 else 'r'));pin((i*39,0,7.1),Z,3,'brass',12)
@asset('enamel_hook')
def hook():
 begin('hook')
 box((0,0,4),(36,64,8),'enamel',2,Z,rad=16,n=4)
 pipe([(0,y,z) for y,z in [(-7,7),(-16,16),(-21,28),(-21,42),(-15,51),(-5,56),(1,57)]],5.3,'enamel',14)
 turn((0,0,57),[(-3,6),(1,9),(7,9),(11,6),(12,2)],'enamel',Y,16)
 for s in (-1,1):
  begin('screw_'+('t' if s==1 else 'b'))
  pin((0,s*23,8),Z,3,'iron',11)
@asset('privacy_bolt','counter')
def bolt():
 for x,w,name in [(-13,75,'plate'),(41,19,'keeper')]:
  begin(name)
  box((x,0,2.5),(w,32,5),'brass',1.2,front=('scar',1.6),n=3)
  for s in [-1,1]:
   begin(name+('_t' if s>0 else '_b'))
   pin((x+(-26 if x<0 else 0),s*10.5,5),Z,2.3,'iron',12)
 for i,x in enumerate([-36,15,41]):
  begin('socket_'+str(i))
  turn((x,0,11),[(-7,5.4),(-7,7.4),(-5,8),(5,8),(7,7.4),(7,5.4)],'brass',X,18,loop=True)
 begin('slide')
 rod((-49,0,11),(45,0,11),5,'brass',20,.9)
 turn((-10,0,11),[(3,4),(8,3),(13,5),(14,7),(17,7),(20,4)],'brass',Z,18)
@asset('braces','counter')
def braces():
 begin('nail')
 rod((0,216,0),(0,216,42),2.6,'iron',10)
 pin((0,216,42),Z,6,'iron',14)
 for s,tag in [(-1,'l'),(1,'r')]:
  begin('web_'+tag)
  rows=[]
  for i in range(23):
   q=i/22
   y=-204+411*q
   x=s*(27+19*sin(3.65*q)+4*sin(6*q))*(1-.67*q**5)
   z=21+7*sin(7*q+s)+s*2
   rows.append([(x+a,y,z-b+a*.2*sin(q*8)) for a,b in rect(22.23,3)])
  shell(rows,'web')
  begin('tab_'+tag)
  box((rows[0][1][0]-11,-219,rows[0][0][2]),(24,45,5),'leather',1,rad=10,n=2)
  hx=rows[0][1][0]-11
  hz=rows[0][0][2]+2.55
  rod((hx,-229,hz-.25),(hx,-229,hz+.25),3.2,'dark',12)
  box((hx,-223,hz),(1.75,11,.25),'dark',0)
  beam((s*9,210,14),(s*16,-198,9),19,2.3,'web',.35)
  box((s*16,-206,9),(22,31,4),'leather',1,rad=8,n=2)
  begin('buckle_'+tag)
  x=rows[7][1][0]-11;z=rows[7][0][2]+5
  for a in [-1,1]:
   box((x+13*a,-73,z),(3,31,4),'brass',.66)
   box((x,-73+14*a,z),(25,3,4),'brass',.6)
 begin('yoke')
 box((0,204,22),(48,35,8),'leather',1.6,rad=9,n=3)
 pin((0,204,26),Z,3)
@asset('duckboard','furniture')
def board():
 for i in range(9):
  begin('slat_%02d'%(i+1),'Z')
  x=(i-4)*78
  box((x,42,0),(69,27,431.8),'wetpine',4,Y,n=5)
  for s in (-1,1):
   begin('nail_%02d_'%(i+1)+('a' if s<0 else 'b'))
   pin((x,55.5,s*163),Y,4,'iron',13)
 for s in [-1,1]:
  begin('runner_'+('a' if s<0 else 'b'),'X')
  box((0,14.25,s*163),(676,28.5,54),'damp',3,Y,n=4)
@asset('velvet_case','counter')
def case():
 begin('bottom','X')
 box((0,3,0),(194,6,54),'walnut',1.3,Y,rad=6,n=3)
 for sign in [-1,1]:
  begin('rail_'+('a' if sign<0 else 'b'),'X')
  box((0,12,sign*24),(194,14,6),'walnut',1,Y,n=2)
  begin('end_'+('a' if sign<0 else 'b'),'Z')
  box((94*sign,12,0),(6,14,42),'walnut',1,Y,n=2)
 begin('lining')
 box((0,7.7,0),(182,3.4,42),'velvet',.8,Y,n=3)
 for s in [-1,1]:box((0,12,16*s),(182,9,10),'velvet',2,Y,n=2)
 begin('lid','X',(0,19,-27))
 box((0,46,-29),(194,54,6),'walnut',1.45,rad=5,n=3)
 begin('silk','',(0,19,-27))
 box((0,46,-25),(185,46,3),'velvet',.6,front=('caseprint',3.2),n=3)
 for i,x in enumerate((-62,62)):
  begin('hinge_'+str(i))
  rod((x-11,19,-27),(x+11,19,-27),2.7,'brass',14,.6)
 begin('catch')
 box((0,13.3,28),(18,10,3),'brass',.8,n=2)
 pin((0,13,30),Z,2.5)
@asset('chair_fittings','counter')
def chair():
 begin('patent')
 box((0,0,2),(113,38,4),'brass',1.03,front=('patent',4.2),n=4)
 for i in (-1,1):
  begin('screw_'+('l' if i<0 else 'r'))
  pin((i*49,0,4),Z,3,'steel' if i>0 else 'brass',15)
  box((i*49,0,5.28),(3.9,.85,.23),'dark',0)
 begin('sector')
 turn((0,-34,0),[(0,23),(2,24),(6,22),(7,19)],'iron',Z,36,caps=['iron',('gauge',3)])
 begin('lever','',(0,-34,8))
 rod((0,-34,9),(51,-45,9),4,'steel',12,.65)
 pin((0,-34,12),Z,6)
 begin('knob','X',(0,-34,8))
 turn((45,-45,9),[(0,5),(7,8),(15,9),(25,7),(30,4)],'walnut',X,24)
@asset('heater_badge','counter')
def badge():
 begin('iron_seal')
 loft((0,0,0),[(z,ring(56)*[w,h]) for z,w,h in [(0,74,35),(2,80,39),(6,79,38),(9,76,36),(9,74,34),(7,72,32)]],'iron',Z,caps=['dark',('foundry',3)])
 for s in [-1,1]:
  begin('bolt_'+('l' if s<0 else 'r'))
  pin((66*s,0,8),Z,5.7,'iron',8)
 begin('medallion')
 turn((0,-56,0),[(0,18),(3,18),(5,16),(6,15)],'brass',Z,34,caps=['brass',('seal',5)])
@asset('damper_wheel')
def damper():
 begin('wheel')
 turn((0,0,0),[(0,31),(1,37),(4,37),(6,34)],'iron',Z,32,caps=['iron',('vent',2.6)])
 rod((0,0,6),(0,0,14),6,'brass',18,1)
 box((0,0,15),(55,7,7),'iron',1.2,n=3)
@asset('copper_rivets','counter')
def studs():
 for j,s in enumerate([-1,1]):
  for i in range(22):
   begin('rivet_%s_%02d'%('near' if s==1 else 'far',i+1))
   pin(((i-10.5)*61,450,241.25*s),(0,0,-s),5.4,'dullcu',7)
@asset('hair_sweep')
def sweep():
 rng=np.random.default_rng(1882)
 for j in range(28):
  begin('hair_%02d'%j)
  x,z=rng.uniform(-55,55),rng.uniform(-13,13)
  path=[(x+q*12,.24+j*.005,z+1.8*cos(q*2+j)) for q in [-1,-.36,.41,1]]
  pipe(path,.145,'hair',5)
@asset('cup_staples')
def staples():
 for j in range(2):
  begin('wire_'+str(j))
  tor((0,j*2.5,0),6.27,.8,'brass',Y,22,7)
def razor_copy(fancy):
 job('presentation_razor' if fancy else 'shop_razor',1024,False)
 classic()
 job('presentation_razor' if fancy else 'shop_razor',1024,False)
 # Small repair to the ground profile, no change in the pivot or folded envelope.
 vv=data['blade'][0]
 for p in vv[:8*13]:
  if not fancy and p[0] in (-67,-65) and p[1]<6:p[1]+=.78 if p[0]==-65 else .23
  if fancy and p[1]<14:p[2]*=.84
 if fancy:
  for k,(w,h,key,q) in enumerate(charts):
   if key=='horn':charts[k]=(w,h,'bone',q)
 begin('blade')
 box((34,16,2.093),(32,6,.20),'steel',.04,front=(('engrave_a' if fancy else 'engrave_b'),6),n=1)
 if fancy:
  begin('scales')
  for s in [-1,1]:pin((-7,11,5.55*s),(0,0,s),2.4,'gold',6)
@asset('shop_razor')
def shop():razor_copy(False)
@asset('presentation_razor')
def fancy():razor_copy(True)
@asset('rudd_mug')
def old():
 cup_form()
 job('rudd_mug',1024,False)
 for i,(w,h,k,q) in enumerate(charts):
  if k=='china':charts[i]=(w,h,'rudd',1.75)
 del data['soap'];del grain['soap'];del pivot['soap']
 # Worn old rim beside the handle.
 for i in range(11,17):
  data['cup'][0][i*24+8][1]-=1.9
@asset('pencil_names')
def names():
 paper('pencil',112,20,'nameguide',.6,True)
@asset('brass_nail')
def nail():
 begin('nail')
 turn((0,0,0),[(0,3.25),(4,3.6),(5,2.7),(27,2.5),(32,3.5),(33,8),(36,8),(38,5)],'brass',Z,36)




def classic():
 # Closed, cutting edge nested between two scales. Local +X runs from the end pin to the pivot.
 job('razor',1024,False)
 begin('scales')
 for s in (-1,1):
  rows=[]
  for x,r,dy in [(-83.5,3,0),(-82,6,0),(-77,9,0),(-68,10.6,0),(-44,11,0),(-11,10.7,.55),(17,10,1.1),(38,9,1.6),(53,8,2.2),(60,7,2.5),(64,5,2.5),(65,2,2.5)]:
   rows.append((x,rect(3.0,r*2,.98,2)+[0,dy]))
  loft((0,11,s*4),rows,'horn',X,sm=True)
  for x,y in [(-76,11),(56,13.5)]:
   rod((x,y,s*5.5),(x,y,s*6.1),3.2,'brass',11)
   rod((x,y,s*6.1),(x,y,s*6.55),1.68,'steel',10)
 rod((-76,11,-3),(-76,11,3),4,'horn')
 rod((56,13.5,-5),(56,13.5,5),1.6,'brass')
 begin('blade','',(56,13.5,0))
 # 73 mm hollow-ground edge. The thin belly swells back into the spine.
 blade=V([(0,0),(.19,.41),(.44,6.4),(1.06,12.8),(2.23,16.55),(2.23,18.55),(1.82,19.05),(-1.82,19.05),(-2.23,18.55),(-2.23,16.55),(-1.06,12.8),(-.44,6.4),(-.19,.41)])
 loft((0,4.28,0),[(x,blade*[1,q]+[0,19.05*(1-q)]) for x,q in [(-68,.75),(-67,.914),(-65,.982),(-63,1),(5,1),(6,.9),(7,.66),(8,.45)]],'steel',X,sm=False)
 rows=[]
 for x,y,h in [(7,19,7.6),(13,18.6,9),(26,17,10),(43,14.6,10),(56,13.5,11.4),(64,13.55,8),(70,14,6.5),(77,16.5,5),(81,19,5.3),(83.5,19.5,3.4)]:
  rows.append((x,rect(4,h,.75)+[0,y]))
 loft((0,0,0),rows,'spine',X)
def cup_form():
 job('shaving_mug',1024,False)
 begin('cup')
 rows=[(0,32),(1.8,35),(4,35),(6,32),(8,31),(10,33),(15,39),(23,44),(34,46.5),(55,47),(76,46.5),(83,48),(86,48),(89,47),(90,45.8),(89.4,44),(88,43),(81,42.7),(35,42),(24,39),(18,33),(16,28)]
 turn((0,0,0),rows,'china',Y,24,['white','white'])
 pipe([(0,y,z) for y,z in [(73,-43),(75,-51),(79,-62),(78,-71),(73,-78),(65,-82),(54,-82),(43,-78),(34,-70),(27,-59),(23,-48),(23,-41)]],6,'white',9)
 begin('soap')
 turn((0,16,0),[(0,31),(2,35),(8,36.5),(13,36),(16,33),(17,29),(15,24),(13,16)],'soap',Y,14)
