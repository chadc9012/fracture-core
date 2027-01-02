# usage: addm.py MID HULL0  -> drafts mission MID from conv-14 into ch15.py, rebuilds, reports uncast speakers
import json,re,sys,subprocess,os
mid,h=sys.argv[1],sys.argv[2]
os.chdir('/home/claude/fracture-core/godot-world-fracture')
FILE,CONST=(sys.argv[3],sys.argv[4]) if len(sys.argv)>4 else ('conv-14.txt','CONV14')
env=dict(os.environ,SRC=json.dumps({mid:[FILE,CONST]}),HULL0=h,OUT='/home/claude/work/g_out.json')
print(subprocess.run(['python3','/home/claude/work/gen159.py'],env=env,capture_output=True,text=True).stdout)
g=json.load(open('/home/claude/work/g_out.json'))
p='tools/campaign/story/ch15.py'; s=open(p).read()
anchor='\n]))\n'; assert s.count(anchor)==1
i=s.index(anchor); s=s[:i+1]+g['out']+s[i+1:]
if g["stages"]: s=s.replace("STAGES = {","STAGES = {"+", ".join("%r: %r"%kv for kv in g['stages'].items())+", ",1)
if g["bosses"]: s=s.replace("BOSSES = {","BOSSES = {"+", ".join("%r: %r"%kv for kv in g['bosses'].items())+", ",1)
open(p,'w').write(s); print(g['bosses'],'hull_next',g['hull_next'])
print(subprocess.run(['python3','tools/campaign/aftershock.py'],capture_output=True,text=True).stdout.strip().splitlines()[-1])
a=json.load(open('data/dialogue/aftershock.json')); out={}
def walk(x):
    if isinstance(x,dict):
        if 'id' in x and 'speaker' in x and 'text' in x: out[x['id']]=x['speaker']
        for v in x.values(): walk(v)
    elif isinstance(x,list):
        for v in x: walk(v)
walk(a)
cast=set(re.findall(r'^    "([^"]+)": \(',open('tools/make_voices.py').read(),re.M)); sp={}
for k,v in out.items():
    if k.startswith('A%s_'%mid): sp[v]=sp.get(v,0)+1
print(sp); print('UNCAST',{k:v for k,v in sp.items() if k not in cast and k!='PLAYER'})
print(subprocess.run(['python3','/home/claude/work/bossname.py',mid,FILE],capture_output=True,text=True).stdout)
