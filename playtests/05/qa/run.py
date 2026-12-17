import socket,os,sys,time,json,shutil,subprocess,pathlib,traceback
from pathlib import Path
base=Path(__file__).resolve().parent.parent
name=sys.argv[1]
out=base/'qa'/name
out.mkdir(exist_ok=True)
slot=base/'profiles'/name/'godot/app_userdata/Salt Creek/saves'
slot.mkdir(parents=True,exist_ok=True)
for n in [2,3,4]:
 shutil.copy(base/f'prev/day{n}.save',slot/f'day{n}.save')
shutil.copy(slot/f'day{sys.argv[2]}.save',slot/'slot1.save')
os.environ['XDG_DATA_HOME']=str(base/'profiles'/name)
port=18731+int(sys.argv[2])+ (20 if name=='first' else 0)
args=[str(base/'godot'),'--headless','--fixed-fps','30','--render-thread','safe','--','--dev-bridge',f'--bridge-port={port}','--world=valley','--missions','--greybox-ground','--no-scatter','--no-railway','--no-farmhouse','--no-street-dress']
p=subprocess.Popen(args,cwd=base/'game',stdout=open(out/'engine.log','w'),stderr=subprocess.STDOUT)
fp=open(out/'trace.jsonl','w')
def connect():
 for _ in range(1800):
  if p.poll()!=None: raise Exception(p.returncode)
  try:
   s=socket.create_connection(('127.0.0.1',port),timeout=.5);s.settimeout(150);return s,s.makefile('rb')
  except OSError: time.sleep(.1)
 raise TimeoutError
def cmd(c):
 global s,f
 s.sendall((c+'\n').encode())
 a=json.loads(f.readline())
 print(json.dumps(dict(request=c,**a)),file=fp,flush=True)
 if a.get('reloading'):
  f.close();s.close();time.sleep(.6);s,f=connect()
 return a
def batch(cs):
 for c in cs.split('|'):cmd(c)
def snap():batch('read frame|read player|moment_result|read screen 30|story|notebook')
try:
 s,f=connect()
 batch(('' if name in ['first','dawn'] else 'wait 2|')+'saves|continue|saves|wait 3')
 snap()
 if name=='dawn':
  batch('wait 6');snap()
  batch('continue|saves|wait 5');snap()
 else:exec((base/'qa'/(name+'.py')).read_text())
 cmd('quit'); p.wait(35)
finally:
 if p.poll() is None:p.kill()
 print('exit',p.wait())
