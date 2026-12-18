from typecase import font
from PIL import Image,ImageDraw
from math import *
from pathlib import Path
import numpy as np,subprocess
font.update({'0':font['O'],'1':'02 20 26/06 46','2':'01 10 30 41 42 06 46','3':'00 40 23 33 44 45 36 16 05','4':'36 30 04 44','5':'40 00 03 33 44 45 36 06','6':'40 20 01 06 46 43 03','7':'00 40 16','8':'10 30 41 42 33 44 45 36 16 05 04 13 02 01 10/13 33','9':'06 36 45 41 30 10 01 02 13 43','.':'26 25','-':'03 43',"'":'20 21','/':'06 40','&':'46 01 10 20 31 32 04 05 16 26 43'})
labels='patent gauge foundry seal vent caseprint engrave_a engrave_b ledger_l ledger_r ticket receipt photo notice miracle rose dime seated number1 number2 nameguide alumlabel soapstamp rudd'.split()
def draw(key,W,H):
 # All lettering uses original stroke outlines in a normalized design grid.
 half=key.startswith('label_')
 w=W//2 if half else W
 bg='#e4d2a7';ink='#31241c';red='#83392a';blue='#244454';green='#355747';gold='#ac7732';trim='#bd954e';rust='#683126'
 if key in ('foundry','vent'):bg,ink,red='#3c3934','#a3977f','#91826b'
 if key in ('seal','patent'):bg,ink,red='#b58b45','#37231b','#64411f'
 if key in ('gauge','engrave_a','engrave_b','dime','seated'):bg,ink,red='#b7b4a9','#3c3633','#737068'
 if key in ('caseprint',):bg,ink,red='#661927','#efd48d','#c78d52'
 if key in ('number1','number2','rose','rudd'):bg,ink,red='#dbd3bc',blue,red
 if key=='notice':bg,ink,red='#e6d5ab','#243d36','#802f1c'
 if key=='soapstamp':bg,ink,red='#c1a46c','#836238','#927445'
 if key=='nameguide':bg,ink,red='#916541','#483226','#614432'
 if key=='rudd':w=W
 D=2 if w>320 else 4
 canvas=Image.new('RGB',(w*D,H*D),bg)
 pen=ImageDraw.Draw(canvas)
 def xy(x,y):return (round(w*D*x/100),round(H*D*y/100))
 def line(c,b,*points):pen.line([xy(*q) for q in points],fill=c,width=max(1,round(min(w,H)*D*b/100)),joint='curve')
 def box(x,y,a,b,c):pen.rectangle([xy(x,y),xy(a,b)],fill=c)
 def oval(x,y,r,h,c,fill=None,b=.6):pen.ellipse([xy(x-r,y-h),xy(x+r,y+h)],fill=fill,outline=c,width=max(1,round(min(w,H)*D*b/100)))
 def poly(c,*points):pen.polygon([xy(*q) for q in points],c)
 def rule(m,n,c,b=.6):line(c,b,(m,n),(100-m,n),(100-m,100-n),(m,100-n),(m,n))
 def word(label,x,y,width,height,c,script=False,weight=1,arch=0):
  label=label.upper();rng=np.random.default_rng(331+int(y*24))
  units=[3.25 if ch in ' .I1' else 6.1 for ch in label];q=width/sum(units);pos=x-width/2
  for a,ch in zip(units,label):
   if ch==' ':pos+=a*q;continue
   centre=pos+a*q/2
   lift=arch*((centre-x)/width*2)**2+(rng.uniform(-.08,.08)*height if script else 0)
   def pt(i,j):
    t=j/6-.5
    return (centre+q*(i-(0 if ch=='I' else 2)-t*(1.47 if script else 0)),y+t*height+lift)
   if ch=='É':
    line(c,.34,pt(1,-.55),pt(3,-1.64));ch='E'
   for path in font[ch].split('/'):
    args=[tuple(map(int,v)) for v in path.split()]
    for (i,j),(k,l) in zip(args,args[1:]):
     bold=i==k and abs(j-l)>1 or (i-k)*(j-l)>2
     thick=min(q*w/100,height*H/610)*weight
     stroke=thick*(.94 if bold else .59)*( .74 if script else 1)
     pen.line([xy(*pt(i,j)),xy(*pt(k,l))],fill=c,width=max(1,round(D*stroke)))
     if bold and not script:
      for a1,b1 in [(i,j),(k,l)]:
       if b1 in (0,6):
        xx,yy=pt(a1,b1);pen.line([xy(xx-q*.86,yy),xy(xx+q*.86,yy)],fill=c,width=max(1,round(.52*thick*D)))
   pos+=a*q
 def scroll(y,c):
  for s in (-1,1):
   line(c,.7,(50+7*s,y),(50+s*18,y-1),(50+s*33,y+1),(50+s*39,y))
   poly(c,(50+13*s,y),(50+s*18,y-2),(50+s*28,y))
   oval(50+s*5,y,1.3,1.25,c,c)
  poly(c,(47,y),(50,y-2.7),(53,y),(50,y+2.7))
 def leaves(x,y,r,c):
  for s in (-1,1):
   line(c,.6,*[(x+s*r*sin(a),y+r*cos(a)) for a in np.linspace(.08,2.55,28)])
   for a in np.linspace(.2,2.4,10):
    p=x+s*r*sin(a);q=y+r*cos(a)
    for sg in [-1,1]:
     dx=s*r*(.19*cos(a)+sg*.12*sin(a));dy=r*(-.19*sin(a)+sg*.12*cos(a))
     poly(c,(p,q),(p+.48*dx-.25*dy,q+.48*dy+.25*dx),(p+dx,q+dy),(p+.5*dx+.21*dy,q+.5*dy-.21*dx))
 if half:
  name,house,shade,colour={'bay_rum':('BAY RUM','PACKET LINE','WEST INDIAN',red),'hair_oil':('HAIR OIL','RED MESA','FINE POMADE',green),'hair_tonic':('TONIC','MIRACLE','HAIR RESTORER',rust),'florida_water':('FLORIDA','SWALLOW','TOILET WATER',blue)}[key[6:]]
  rule(2,2,colour,1.6);rule(5,5,gold,.65);rule(7,7,colour,.42)
  word(house,50,15,65,6.5,colour,arch=1.6)
  oval(50,33,25,12,colour,colour);oval(50,33,22.5,10.5,trim)
  if key=='label_bay_rum':
   poly(bg,(35,36),(67,36),(61,40),(41,40));line(bg,1,(49,25),(49,37));poly(bg,(47,26),(47,35),(37,35));poly(trim,(51,28),(51,35),(64,35))
  elif key=='label_florida_water':
   poly(bg,(31,28),(46,30),(52,33),(61,29),(70,27),(59,34),(54,35),(48,40),(45,34))
  elif key=='label_hair_tonic':
   for i in range(8):
    a=pi*i/4
    oval(50+7*cos(a),33+5*sin(a),2.6,1.85,trim,trim)
   oval(50,33,4,3,bg,bg)
  else:
   poly(trim,(30,38),(44,28),(53,35),(57,31),(70,38))
   oval(55,29,3.2,2.6,bg,bg)
  word(name,50,55,79,13,colour,weight=1.25)
  word(shade,50,69,72,5.3,ink);scroll(77,gold);word('FOR THE TOILET',50,86,65,4.4,colour)
 elif key in ('ledger_l','ledger_r'):
  for j in range(14):line('#87a09c',.28,(2,19+j*5.5),(98,19+j*5.5))
  for x in (15,73,75,91):line('#b07466',.29,(x,13),(x,94))
  word('C. BELL',50,5,49,4.3,blue); word('SATURDAY   AUG 12   1882' if key=='ledger_l' else 'ACCOUNTS   AUG 1882',50,10,78,2.7,red)
  word('HOUR',8,16,12,1.9,red);word('NAME   AND   SERVICE',43,16,48,2.25,red);word('CTS',83,16,9,2,red)
  rows=[('7','COLBY   SHAVE','10'),('8','STROUD   BATH','25'),('9','PRATT   SHAVE','10'),('10','TUTTLE   BOTH','35'),('11','PECK    SHAVE','10'),('1','BÉRUBÉ   BATH','25'),('2','HOLLIS   SHAVE','10'),('3','HADLEY   BOTH','35'),('5','YOUNT   SHAVE','10'),('6','COE   BATH','25')] if key=='ledger_l' else [('2','L. STILES','10'),('3','L. PECK','35'),('4','H. YOUNT','25'),('8','E. STROUD','10'),('9','A. VOGEL','35'),('10','J. PRATT','10'),('11','L. PECK','10')]
  for i,(hour,detail,cost) in enumerate(rows):
   y=22+5.5*i
   for t,x,b in [(hour,8,4.3*len(hour)),(detail,18+1.88*len(detail),3.75*len(detail)),(cost,83,9)]:
    word(t,x,y,b,3.25,'#32323a',True,1.36)
   if i in ([1,4,6] if key=='ledger_l' else [0,2,3,5]):line(blue,.47,(17,y+.5),(82,y-1))
  if key=='ledger_r':
   for x,y in [(57,21),(60,24),(60,38.3),(62,49.6)]:word('PAID',x,y,21,3.25,red,True,1.48)
   word('L. PECK   OWES 45',46,71,62,4.1,ink,True,1.42)
   word('COAL   2 SACKS',41,87,53,3.7,blue,True,1.24)
  else:word('FRESH LINEN   6',50,88,59,3.5,ink,True,1.3)
 elif key=='photo':
  rule(1.8,2,bronze if False else gold,.5)
  iw,ih=int(w*D*.88),int(H*D*.86)
  photo=subprocess.check_output(['ffmpeg','-v','error','-i',str(Path(__file__).parent/'opening_day_game.png'),'-vf',f'scale={iw}:{ih}:flags=lanczos','-f','rawvideo','-pix_fmt','rgb24','-'])
  canvas.paste(Image.frombytes('RGB',(iw,ih),photo),xy(6,4))
  word('C. BELL   1879',50,93.6,65,3.2,ink,True,1.12)
 elif key=='notice':
  rule(3,4,ink,1.35);rule(4.6,6,red,.4)
  word('BATHS',50,22,53,14.8,ink,weight=1.32)
  word('25 CENTS',50,40,44,9.4,red)
  scroll(50,ink);word('CLEAN TOWELS FURNISHED',50,59,79,5.5,ink)
  word('GENTLEMEN ARE REQUESTED',50,73,81,5.5,ink);word('TO LEAVE THE WATER IN THE TUB.',50,84,85,5.1,red)
 elif key=='miracle':
  word('THE SALT CREEK CLARION',50,6,86,3.2,ink);line(ink,.8,(4,10),(96,10))
  word('BALD?',50,21,68,12,ink,weight=1.45)
  word('MIRACLE',50,35,72,9,ink);word('HAIR RESTORER',50,45,79,6,ink)
  scroll(53,ink);word('A LUXURIANT GROWTH',50,61,81,4,ink)
  word('IN SEVEN DAYS',50,68,60,4,ink)
  word('ASK YOUR BARBER',50,76,68,3.4,ink)
  line(ink,.8,(4,81),(96,81))
  word('STILL WAITING',49,90,83,6,blue,True,1.36,arch=-2)
  line(blue,.75,(16,96),(83,94))
 elif key in ('receipt','ticket'):
  rule(3,5,red,.7);rule(4,7,red,.32)
  word('BELL  /  BARBER',50,19,74,10,blue)
  word('ONE SHAVE' if key=='ticket' else 'BATH   NO. 2',50,40,78,14,ink)
  word('10 CENTS' if key=='ticket' else '25 CENTS',50,61,51,10,red)
  word('SALT CREEK   COLO.',50,80,76,6.6,blue)
 elif key in ('patent','caseprint','foundry','alumlabel','engrave_a','engrave_b','nameguide','soapstamp'):
  a,b={'patent':('OHIO CHAIR WORKS','PAT. 1878   NO. 16'),'caseprint':('C. BELL','DENVER   1878'),'foundry':('COAL   /   WOOD','NO. 2   BATH HEATER'),'alumlabel':('ALUM','BLOCK'),'engrave_a':('FINEST SILVER STEEL','C. BELL'),'engrave_b':('RIVER CUT','CAST STEEL'),'nameguide':('TUTTLE','6'),'soapstamp':('SHAVE','SOAP')}[key]
  if key=='foundry':
   oval(50,50,49,48,red,b=2);oval(50,50,46,44,ink)
  elif key=='soapstamp':oval(50,50,46,46,ink)
  else:rule(3,8,red,1.22)
  word(a,50,38,69 if key!='foundry' else 61,19,ink,weight=1.28);word(b,50,68,60 if key!='soapstamp' else 50,13,ink)
 elif key in ('dime','seated','seal','rose','gauge','vent','number1','number2'):
  for r in (45,48):oval(50,50,r,r,ink,b=1.15)
  if key in ('dime','rose'):
   leaves(50,48,34,red)
   if key=='dime':
    word('ONE',50,43,36,12,ink);word('DIME',50,60,42,12,ink)
   else:
    for i in range(8):
     a=i*pi/4;oval(50+10*cos(a),52+11*sin(a),7,7,red,red)
    oval(50,52,7,7,gold,gold)
  elif key=='seated':
   word('1881',50,84,31,8,ink)
   oval(45,24,5,6,ink,ink);line(red,3,(63,69),(71,18));poly(red,(29,73),(32,56),(43,31),(50,31),(57,50),(49,54),(61,73))
   line(ink,2,(44,35),(36,42),(27,41));line(ink,3,(49,37),(64,46),(68,32));oval(31,58,9,13,ink,red)
  elif key=='seal':word('HIGH',50,31,50,12,ink);word('PASS',50,50,57,13,ink);word('1877',50,69,43,9,ink)
  elif key=='gauge':
   for i in range(12):
    a=i*pi/6;line(ink,2,(50+38*sin(a),50+38*cos(a)),(50+28*sin(a),50+28*cos(a)))
  elif key=='vent':
   for i in range(6):
    a=i*pi/3;poly('#161512',*[(50+r*sin(a+d),50+r*cos(a+d)) for d,r in [(0,13),(0,39),(.55,39),(.55,13)]])
  else:word(key[-1],50,51,35 if key[-1]=='2' else 23,49,ink,weight=1.32)
 elif key=='rudd':
  # Turned cup exterior spans about half this chart.
  for y in [48,50,87,96]:line(gold,1,(0,y),(100,y))
  oval(75,71,13,13,red,b=1.3);oval(75,71,12.4,12.2,gold)
  word('C. RUDD',75,66,17,4.5,red)
  oval(71.6,75,2.3,3.2,gold,b=1);line(gold,1.6,(73,75),(81,75),(81,78));line(gold,1.1,(79,75),(79,77))
 if key in ('engrave_a','engrave_b'):canvas=canvas.transpose(Image.Transpose.ROTATE_180)
 return np.asarray(canvas.resize((w,H),Image.Resampling.LANCZOS),dtype='f')
