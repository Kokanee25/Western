"""Lettering, trade pictures and gilt for the regulars. All coordinates in atlas pixels."""
from math import pi,sin,cos
from PIL import Image,ImageDraw
import numpy as np
import json
from pathlib import Path
here=Path(__file__).resolve().parent

font={
'A':'06 20 46/14 34','B':'00 06/00 30 41 42 33 03/33 44 45 36 06',
'C':'41 30 10 01 05 16 36 45','D':'06 00 30 41 45 36 06',
'E':'41 40 00 06 46 45/03 33','F':'41 40 00 06/03 33',
'G':'41 30 10 01 05 16 36 45 43 23','H':'00 06/40 46/03 43',
'I':'00 06','J':'40 45 36 16 05 04','K':'00 06/40 03/13 46',
'L':'00 06 46 45','M':'06 00 24 40 46','N':'06 00 46 40',
'O':'10 30 41 45 36 16 05 01 10','P':'06 00 30 41 42 33 03',
'Q':'10 30 41 45 36 16 05 01 10/24 47','R':'06 00 30 41 42 33 03/23 46',
'S':'41 30 10 01 02 44 45 36 16 05','T':'01 00 40 41/20 26',
'U':'00 05 16 36 45 40','V':'00 26 40','W':'00 16 23 36 40',
'X':'00 46/40 06','Y':'00 23 40/23 26','Z':'00 40 06 46'}
palette=dict(navy='#213f58',red='#792c28',green='#315141',teal='#1f5658',plum='#573145',brown='#613820')
ivory='#e6d7bb';umber='#39251a';ink='#302328';gilt='#c29743';bronze='#966025';light='#f6dc89'
leaf='#425437';sage='#89905a';rose='#a53225';blush='#e89165';blue='#3e6f83';iron='#525559';silver='#aea796';oak='#975226';ochre='#d28b3d'
S=5
def face(p):
 im=Image.new('RGB',(256*S,168*S),ivory)
 mt=Image.new('L',im.size,0)
 paint,plate=ImageDraw.Draw(im),ImageDraw.Draw(mt)
 def dispatch(fn,args,c,b=0):
  for pen,col in [(paint,c),(plate,190 if c in (gilt,bronze,light) else 0)]:
   if fn=='line':pen.line(args,fill=col,width=max(1,round(b*S)),joint='curve')
   elif fn=='poly':pen.polygon(args,fill=col)
   else:pen.ellipse(args,fill=col)
 def pt(x,y):return (round(x*S),round(y*S))
 def line(c,b,*pts):dispatch('line',[pt(*v) for v in pts],c,b)
 def poly(c,*pts):dispatch('poly',[pt(*v) for v in pts],c)
 def disk(c,x,y,r,h=None):
  if h is None:h=r
  dispatch('oval',[pt(x-r,y-h),pt(x+r,y+h)],c)
 def arc(c,b,x,y,w,h,start,end):
  line(c,b,*[(x+w*cos(a),y+h*sin(a)) for a in np.linspace(start*pi/180,end*pi/180,70)])
 def twig(a,b,wide,c):
  x,y=a;u,v=b;length=max(.01,((x-u)**2+(y-v)**2)**.5)
  dx=(v-y)*wide/length;dy=(x-u)*wide/length
  poly(c,a,((x+u)*.5+dx,(y+v)*.5+dy),b,((x+u)*.5-dx,(y+v)*.5-dy))
 def box(c,x,y,w,h):poly(c,(x,y),(x+w,y),(x+w,y+h),(x,y+h))
 def flower(x,y,r,hue):
  for i in range(5):
   a=i*2*pi/5+.2
   disk(hue,x+.57*r*cos(a),y+.57*r*sin(a),r*.48)
   disk(blush if hue==rose else ivory,x+.68*r*cos(a),y+.68*r*sin(a),r*.19)
  disk(gilt,x,y,.33*r);disk(umber,x,y,.17*r)
 def bar(a,b,w,col):
  line(umber,w+2,a,b);line(col,w,a,b);line(ochre if col==oak else silver,w*.22,(a[0],a[1]-.7),(b[0],b[1]-.7))
 theme=palette[p['ground']]
 n=p['tile']
 # Fine double rules follow the arched name panel.
 arch=12+(n%3)*2
 def curve(x):return arch*((x-128)/94)**2
 w=95 if n%3 else 100
 for side in [-1,1]:
  x=128+side*(w-10)
  poly(theme,(x,43),(x+side*23,35),(x+side*17,56),(x+side*24,70),(x-4*side,74))
  line(gilt,1.7,(x,46),(x+side*21,39),(x+side*15,56),(x+side*21,67),(x,70))
 for off,height,c in [(0,46,gilt),(1.7,42.6,theme),(4.5,37,bronze),(5.6,34.8,theme)]:
  path=[(x,16+off+curve(x)) for x in np.linspace(128-w+off*.6,128+w-off*.6,80)]
  poly(c,*path,*[(x,y+height) for x,y in reversed(path)])
 for side in [-1,1]:
  x=128+side*(w-5);disk(gilt,x,52,2.6);disk(umber,x,52,1)
 text=p['lettering']
 widths=[1.75 if c==' ' else 1.2 if c=='.' else .55 if c=='I' else 4.2 for c in text]
 span=sum(widths)+1.76*(len(text)-1)
 dx=min(3.64,(2*w-28)/span);left=128-span*dx*.5
 for c,ww in zip(text,widths):
  x=left+ww*dx*.5;left+=(ww+1.76)*dx
  def point(i,j):
   X=x+(i-(0 if c=='I' else 2))*dx
   return X,28.7+curve(X)+j*3.27
  if c==' ':continue
  if c=='.':
   disk(light,x,47.25+curve(x),1.7);continue
  if c=='É':line(light,1.9,point(1,-.8),point(3,-1.65));c='E'
  for path in font[c].split('/'):
   pts=[tuple(map(int,list(s))) for s in path.split()]
   for (a,b),(u,v) in zip(pts,pts[1:]):
    thick=(a==u and abs(v-b)>1) or (a!=u and (v-b)*(u-a)>0 and abs(v-b)>2)
    weight=min(3.5,dx*1.18) if thick else 2.05
    line(light,weight,point(a,b),point(u,v))
    if thick:
     for i,j in ((a,b),(u,v)):
      if j in (0,6):
       X,Y=point(i,j);line(light,1.55,(X-dx*.65,Y),(X+dx*.65,Y))
 # A swag of hand-painted leaves, flowers or grain on either side.
 for side in (-1,1):
  def sym(x,y):return 128+side*x,y
  for k in range(2):
   path=[sym(22+62*sin(a)+k*3,140-61*(1-cos(a))+k*3) for a in np.linspace(0,1.61,30)]
   line(bronze if not k else gilt,1.1,*path)
  for j in range(8):
   a=.22+j*.178;X=22+62*sin(a);Y=140-61*(1-cos(a))
   for sign in [-1,1]:
    end=sym(X+(8*cos(a)+sign*8*sin(a)),Y+(-8*sin(a)+sign*9*cos(a)))
    twig(sym(X,Y),end,3.4 if n%2 else 2.6,(leaf if sign>0 else sage) if n%4!=1 else (bronze if sign>0 else gilt))
    line(gilt,.75,sym(X,Y),end)
  for xx,yy in [(94,102),(97,94),(92,115),(99,85)]:
   disk(bronze,*sym(xx,yy),1.75)
  if n%4!=1:
   flower(*sym(75,108),7.6,blue if n%3==0 else rose)
   flower(*sym(60,126),5.6,rose if n%3==0 else blue)
   flower(*sym(84,88),4.8,rose)
  else:
   arc(gilt,2,*sym(68,101),14,13,0,333);disk(rose,*sym(67,101),3)
  line(gilt,1.7,sym(0,142),sym(23,137),sym(41,142))
  twig(sym(0,142),sym(26,149),3.3,theme)
 disk(bronze,128,142,4);disk(gilt,128,142,2.4)
 art=p['design']
 if art=='watch':
  arc(bronze,2.3,128,71,6,6,0,360);box(gilt,124,73,8,6)
  for radius,c in [(29,umber),(27.7,bronze),(26,gilt),(24,ink),(22.8,'#f6e8bf')]:disk(c,128,105,radius)
  for j in range(12):
   a=j*pi/6
   line(ink,1.65,(128+21*sin(a),105-21*cos(a)),(128+17*sin(a),105-17*cos(a)))
  for angle,l,width in [(306.5,13,2.85),(78,19,2)]:
   line(ink,width,(128,105),(128+l*sin(angle*pi/180),105-l*cos(angle*pi/180)))
  disk(rose,128,105,2.3)
 elif art=='picks':
  for s in [1,-1]:
   bar((128+s*21,78),(128-s*25,131),4,oak)
   a,b=128+s*17,83
   poly(iron,(a-s*22,b-13),(a-s*8,b-10),(a+s*12,b+7),(a+s*17,b+20),(a+s*5,b+8),(a-s*13,b-8))
   line(silver,1.5,(a-s*18,b-12),(a-s*8,b-8),(a+s*11,b+8))
  box(umber,120,128,16,3);box(gilt,125,117,6,11)
  twig((128,115),(131,103),3.5,rose)
 elif art=='ram':
  for s in [-1,1]:
   X=128+18*s
   disk(umber,X,95,17,20);disk(ochre,X,95,15,18);disk(bronze,X,97,11,13);disk(umber,X,97,7,9)
   for k in range(9):
    a=pi*k/8
    line(oak,1.3,(X+10*cos(a),95-12*sin(a)),(X+15*cos(a),95-18*sin(a)))
   twig((128,99),(128+33*s,90),6,oak)
  poly(umber,(109,91),(117,81),(140,81),(147,91),(138,125),(128,132),(118,125))
  poly('#c2ac82',(112,92),(119,83),(138,83),(144,92),(136,124),(128,129),(120,124))
  for j in range(-2,3):disk('#f4e9c9',128+j*5,87+j*j*.9,5.5)
  for s in [-1,1]:
   disk(ink,128+9*s,102,2.6,1.7);disk(umber,128+4*s,121,2)
   line(oak,1.6,(128+s*4,106),(128+s*7,116))
  line(umber,1.3,(124,125),(128,126),(132,125))
 elif art=='quill':
  poly(ink,(97,130),(101,111),(109,107),(109,101),(125,101),(125,107),(132,112),(136,130))
  poly(blue,(102,124),(105,112),(125,112),(130,125))
  line(gilt,2,(106,101),(128,101));line(gilt,2,(97,130),(136,130))
  poly(theme,(119,104),(126,81),(144,72),(162,69),(155,83),(145,96))
  for j in range(9):
   x=124+j*3.6;y=100-j*3
   line(sage,1.5,(x,y),(x+1,y-10));line(blue,2,(x,y),(x+9,y-1))
  line(gilt,2.3,(116,111),(133,92),(159,71))
  arc(ink,1.4,145,126,13,4,170,460)
 elif art=='anvil':
  poly(ink,(85,96),(99,96),(105,91),(157,91),(157,102),(143,106),(139,111),(139,118),(151,124),(154,130),(103,130),(107,124),(119,118),(119,110),(114,106),(99,105))
  poly(iron,(91,97),(151,94),(151,100),(137,107),(134,118),(118,122),(123,117),(122,107))
  line(silver,2,(105,93),(155,93));line(bronze,2,(110,126),(148,126))
  bar((96,75),(143,89),3,oak);bar((143,75),(137,92),9,iron)
 elif art=='fiddle':
  bar((109,120),(150,74),4,umber)
  for x,y,r in [(110,116,14),(124,101,11)]:
   disk(umber,x,y,r,r);disk(oak,x,y,r-1.5);disk(ochre,x-2,y-2,r*.62)
  line(ink,5,(107,119),(137,85));line(gilt,1.2,(104,124),(149,73))
  line(umber,2.2,(149,68),(155,73),(151,78))
  bar((148,128),(100,77),1.4,oak);line(ink,1.4,(153,126),(104,76))
  for j in range(3):disk(ink,145+j*3,84-j*3,1.6)
 elif art=='piano':
  box(umber,95,78,66,46);box(oak,99,81,58,18);box(ink,92,97,72,15)
  for j in range(15):
   x=96+j*4.3;box(ivory,x,100,3.8,9)
   if j%7 not in [2,6]:box(ink,x+3,99,2,6)
  for x in [98,154]:box(umber,x,110,5,20);disk(gilt,x+2,130,3,2)
  box(ochre,93,75,70,3);box(gilt,115,90,26,1.7);disk(gilt,128,85,3)
  for x in [124,131]:line(gilt,2,(x,118),(x,126))
 elif art=='shoe':
  for c,w in [(umber,14),(iron,11),(silver,6)]:
   arc(c,w,128,99,24,27,-36,216)
  for s in [-1,1]:
   bar((128+s*19,85),(128+s*13,75),11,iron)
   for a in [.18,.59,1,1.43]:disk(ink,128+s*24*cos(a),99+27*sin(a),2.2)
  disk(gilt,128,99,5)
  for j in range(8):twig((128,99),(128+12*sin(j*pi/4),99+12*cos(j*pi/4)),2,bronze)
 elif art=='plane':
  for a,b in [((97,87),(145,70)),((145,70),(156,103))]:bar(a,b,4,ochre)
  for i in range(8):line(umber,1,(100+i*6,84-i*2),(101+i*6,87-i*2))
  poly(umber,(89,110),(149,102),(165,110),(165,121),(102,130),(89,124))
  poly(oak,(102,115),(164,109),(164,118),(102,127))
  poly(iron,(121,109),(134,87),(144,89),(132,108))
  arc(umber,5,111,104,9,10,166,366);disk(bronze,151,101,6)
  line(gilt,1.5,(100,126),(161,117))
 elif art=='pretzel':
  path=[(107,116),(120,104),(135,88),(143,81),(151,80),(157,84),(160,90),(160,99),(155,109),(145,117),(135,121),(121,121),(111,117),(101,109),(96,99),(96,90),(99,84),(105,80),(113,81),(121,88),(136,104),(149,116)]
  for c,b in [(umber,10),(oak,7.6),(ochre,4)]:line(c,b,*path)
  for j in range(1,len(path),2):disk(ivory,*path[j],1.1)
  for s in [-1,1]:
   line(bronze,1.7,(128,134),(128+s*31,122))
   for j in range(5):twig((128+s*(3+5*j),133-j*2),(128+s*(9+j*5),126-j*2),2,ochre)
 elif art=='wheel':
  for j in range(14):
   a=pi*j/7;line(oak,3,(128,103),(128+29*sin(a),103+29*cos(a)))
  for c,b,r in [(ink,6,29),(ochre,3,27),(bronze,2,24)]:arc(c,b,128,103,r,r,0,360)
  disk(ink,128,103,8);disk(gilt,128,103,6);disk(umber,128,103,3)
 elif art=='scales':
  box(umber,107,126,42,5);bar((128,125),(128,77),3,bronze);disk(gilt,128,75,5)
  bar((97,85),(159,85),2,bronze);disk(ink,128,85,3)
  for x in (100,156):
   line(ink,1.5,(x-12,110),(x,85),(x+12,110))
   poly(bronze,(x-14,110),(x+14,110),(x+7,117),(x-7,117))
   line(gilt,2,(x-13,111),(x+13,111));disk(gilt,x,108,3)
 elif art=='book':
  poly(rose,(93,95),(128,101),(163,95),(165,125),(128,132),(91,125))
  for s in [-1,1]:
   poly(umber,(128,98),(128+s*15,93),(128+s*33,91),(128+s*33,121),(128+s*17,123),(128,128))
   poly('#f9e8b9',(128,100),(128+s*15,95),(128+s*31,93),(128+s*31,119),(128+s*17,121),(128,126))
   for j in range(5):line(bronze,1.25,(128+6*s,103+4*j),(128+26*s,99+4*j))
  line(rose,2.6,(131,100),(132,133));line(bronze,3,(128,69),(128,93));line(bronze,3,(119,78),(137,78))
 elif art=='cleaver':
  bar((97,82),(155,127),2.7,iron);bar((95,80),(119,99),5,oak)
  bar((99,129),(148,80),4,iron);bar((99,129),(119,109),7,oak)
  poly(iron,(112,99),(135,74),(159,94),(138,118))
  poly(silver,(133,113),(154,90),(159,94),(138,118))
  disk(ivory,134,82,2.5)
 elif art=='parcel':
  poly(umber,(93,91),(136,76),(164,88),(164,119),(118,132),(93,119))
  poly('#dba664',(95,92),(136,78),(161,89),(118,103))
  poly(oak,(95,94),(117,105),(117,129),(95,118))
  poly('#b47c43',(120,105),(162,91),(162,118),(120,129))
  line(ivory,2,(105,124),(105,98),(149,84));line(ivory,2,(142,123),(142,98),(116,85))
  for x in (121,133):arc(umber,1.5,x,88,6,4,0,360)
  line(umber,1.5,(116,95),(127,89),(134,98))
 elif art=='birds':
  for y in [112,122]:bar((92,y),(164,y),3,oak)
  for x in [99,157]:bar((x,112),(x,132),2,umber)
  for s in [-1,1]:
   x=128+s*16
   poly(ink,(x,93),(x+22*s,108),(x+9*s,104))
   disk(ink,x,95,11,10);disk(blue,x+3*s,94,7,4)
   disk(ink,x-6*s,85,7);disk(ivory,x-7*s,84,1.35)
   poly(ochre,(x-11*s,84),(x-17*s,88),(x-10*s,89))
   line(ink,1.4,(x,104),(x,112));line(ink,1.5,(x+4*s,104),(x+5*s,112))
 else:raise ValueError(art)
 return tuple(np.asarray(i.resize((256,168),Image.Resampling.LANCZOS),dtype='f') for i in (im,mt))
