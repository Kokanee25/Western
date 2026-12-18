from pathlib import Path
from math import *
from collections import defaultdict
import numpy as np,sys,json
here=Path(__file__).resolve().parent
root=here.parent/'CashDetails'
V=lambda a:np.array(a,dtype=float)
data={};charts=[];grain={};pivot={};specs={};info={}
def job(name,atlas=1024,reduced=True):
 global asset,res,dual
 asset=name;res=atlas;dual=reduced
def begin(n,axis='',p=(0,0,0)):
 global active
 active=n
 if n not in data:
  data[n]=[[],[],[],[]];grain[n]=axis;pivot[n]=V(p)
def vert(p):
 v=data[active][0];v.append(p);return len(v)-1
def face(a,b,ci,s=False):
 d=data[active];d[1].append(a);d[2].append((ci,b));d[3].append(s)
def chart(w,h,m):
 if type(m)==tuple:m,q=m
 else:q=1
 charts.append((w,h,m,q));return len(charts)-1
def frame(d):
 d=V(d);d/=np.linalg.norm(d)
 u=V([1,0,0]) if abs(d[0])<.9 else V([0,0,-1])
 v=np.cross(d,u);v/=np.linalg.norm(v)
 return V([np.cross(v,d),v,d])
X=(1,0,0);Y=(0,1,0);Z=(0,0,1)
def ring(n,r=1):
 t=np.arange(n)*(2*pi/n);return r*np.stack((np.cos(t),np.sin(t)),1)
def rect(w,h,b=0,n=1):
 if b<=0:return V([[-w/2,-h/2],[w/2,-h/2],[w/2,h/2],[-w/2,h/2]])
 b=min(b,w*.489,h*.489)
 out=[]
 for j,(a,c) in enumerate([(1,-1),(1,1),(-1,1),(-1,-1)]):
  for t in np.linspace((j-1)*pi/2,j*pi/2,n+1):
   out.append((a*(w/2-b)+b*cos(t),c*(h/2-b)+b*sin(t)))
 return V(out)
def shell(rows,m,sm=False,loop=False,caps=None,dist=None):
 # All axial profiles use one unrolled perimeter and separate planar end islands.
 rows=V(rows);nr,n,_=rows.shape
 ix=[[vert(a) for a in row] for row in rows]
 lens=np.linalg.norm(np.roll(rows,-1,axis=1)-rows,axis=-1).mean(0)
 u=np.r_[0,np.cumsum(lens)]
 diff=np.diff(np.concatenate((rows,rows[:1]),0) if loop else rows,axis=0)
 v=np.r_[0,np.cumsum(np.linalg.norm(diff,axis=-1).mean(1))]
 idx=chart(u[-1],v[-1],m)
 info[idx]=(active,rows.mean((0,1)),v/v[-1])
 u=u/u[-1];v=v/v[-1] if dist is None else dist
 for j in range(nr if loop else nr-1):
  z=(j+1)%nr
  for i in range(n):
   k=(i+1)%n
   face([ix[j][i],ix[j][k],ix[z][k],ix[z][i]],[(u[i],v[j]),(u[i+1],v[j]),(u[i+1],v[j+1]),(u[i],v[j+1])],idx,sm if type(sm)==bool else sm[j])
 if loop:return
 for j in [0,-1]:
  row=rows[j]
  ctr=row.mean(0)
  f=frame(np.cross(row[1]-row[0],row[2]-row[0])) if False else None
  norm=np.cross(row-ctr,np.roll(row,-1,axis=0)-ctr).sum(0)
  xy=(row-ctr)@frame(norm)[:2].T
  size=np.ptp(xy,axis=0);uv=(xy-xy.min(0))/size
  cap=chart(*size,m if caps==None else caps[0 if j==0 else 1])
  info[cap]=(active,ctr,None)
  face(ix[j] if j else ix[j][::-1],uv if j else uv[::-1],cap)
def loft(c,rows,m,d=Y,**kw):
 a=frame(d) if np.shape(d)==(3,) else d
 shell([np.column_stack((profile,np.full(len(profile),z)))@a+V(c) for z,profile in rows],m,**kw)
def N(n):return max(5,round(n*(.47 if asset in ('bath_heater','barber_chair') else .535))) if lod else n
def turn(c,profile,m,d=Y,n=16,caps=None,loop=False,sm=True):
 a=ring(N(n));loft(c,[(z,a*r) for z,r in profile],m,d,sm=sm,caps=caps,loop=loop)
def rod(a,b,r,m,n=12,bv=0,caps=None):
 a=V(a);b=V(b);h=np.linalg.norm(b-a)
 if bv==0 or lod:profile=[(0,r),(h,r)]
 else:profile=[(0,r-bv),(bv,r),(h-bv,r),(h,r-bv)]
 turn(a,profile,m,b-a,n,caps)
def box(c,size,m,b=1.8,d=Z,front=None,rad=None,n=1,tilt=None,profile=None):
 w,h,t=size
 if d is Y:w,h,t=w,t,h
 if d is X:w,h,t=t,h,w
 b=min(b,w*.16,h*.16,t*.26)
 if rad==None:rad=b*1.4
 if lod and n==1 and not (asset=='mug_case' and m=='shelfedge'):rad=0
 if lod:n=max(1,n//2)
 if profile==None:
  if not b or (lod and (rad==0 or asset=='mug_case')):profile=[(-t/2,0),(t/2,0)]
  else:profile=[(-t/2,b),(-t/2+b,0),(t/2-b,0),(t/2,b)]
 rows=[(z,rect(w-2*i,h-2*i,max(.12,rad-.6*i) if rad else 0,n)) for z,i in profile]
 loft(c,rows,m,frame(d) if tilt is None else tilt,caps=[m,front or m])
def beam(a,b,w,t,m,bv=1.6):
 c=(V(a)+b)/2;diff=V(b)-a
 box(c,(w,t,np.linalg.norm(diff)),m,bv,tilt=frame(diff))
def pipe(path,r,m,n=10):
 rows=[];path=V(path);a=ring(N(n),r)
 for j,center in enumerate(path):
  d=path[min(j+1,len(path)-1)]-path[max(0,j-1)];d/=np.linalg.norm(d)
  if not j:u=frame(d)[0]
  u=u-d*(u@d);u/=np.linalg.norm(u)
  rows.append(a@V([u,np.cross(d,u)])+center)
 shell(rows,m,True)
def tor(c,r,t,m,d=Y,n=22,k=7,ratio=1):
 profile=[(sin(a)*t,r+cos(a)*t) for a in np.arange(max(4,k//2) if lod else k)*2*pi/(max(4,k//2) if lod else k)]
 if ratio==1:turn(c,profile,m,d,n,loop=True)
 else:loft(c,[(z,ring(N(n),a)*[1,ratio]) for z,a in profile],m,d,sm=True,loop=True)
def pack():
 def attempt(s):
  sizes=[(max(5,round(w*q*s))+8,max(5,round(h*q*s))+8) for w,h,m,q in charts]
  sky=np.zeros(res,dtype=int);out={}
  for i in sorted(range(len(sizes)),key=lambda i:-max(sizes[i])):
   w,h=sizes[i];r=h>w
   if r:w,h=h,w
   if w>res:return
   slots=np.flatnonzero(np.r_[True,sky[1:]!=sky[:-1]])
   y,x=min((sky[x:x+w].max(),x) for x in slots if x+w<=res)
   if y+h>res:return
   sky[x:x+w]=y+h
   out[i]=(x+4,y+4,w-8,h-8,r)
  return out
 s=res/sqrt(sum(w*h*q*q for w,h,m,q in charts))
 for i in range(90):
  p=attempt(s)
  if p:return p
  s*=.945
 raise Exception('packing failed')
def get(d,mapping):
 v,f,uv,s=d
 def conv(t):
  i,values=t;x,y,w,h,r=mapping[i]
  return [((x+w*(b if r else a))/res,1-(y+h*(a if r else 1-b))/res) for a,b in values]
 return np.array(v)/1000,f,[conv(t) for t in uv],s
def build(fun,level=0):
 global lod
 lod=level;data.clear();charts.clear();grain.clear();pivot.clear()
 fun()
def stats(fun):
 for l in (0,1):
  build(fun,l)
  ns={k:sum(len(t)-2 for t in d[1]) for k,d in data.items()}
  v=np.concatenate([d[0] for d in data.values()])
  print(asset,l,sum(ns.values()),np.ptp(v,axis=0).round(2),v.min(0).round(2),len(charts),{k:n for k,n in ns.items() if not k.startswith("stave")})
  if not dual:return
