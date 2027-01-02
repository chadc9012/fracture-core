# usage: bossname.py MID  -> renames the generated boss of mission MID to the script's "BOSS ENCOUNTER: NAME"
import re,sys
mid=sys.argv[1]
t=open('/home/claude/fracture-core/docs/story/fracture-descent/'+(sys.argv[2] if len(sys.argv)>2 else 'conv-14.txt')).read()
seg=t[t.index('Mission %s —'%mid):]
body=seg[:seg.find('Rewards')]
m=re.search(r'\*\*BOSS ENCOUNTER:\s*([^*]+)\*\*',body) or re.search(r'^#+\s*Boss\s*[—:-]\s*(.+)$',body,re.M|re.I)
if not m: print('no boss heading'); sys.exit()
name=m.group(1).strip().title().replace("'S","'s")
p='/home/claude/fracture-core/godot-world-fracture/tools/campaign/story/ch15.py'; s=open(p).read()
r=re.compile(r'\{"id": "%s[A-Z]", "title": (\'[^\']*\'|"[^"]*"), "location": (\'[^\']*\'|"[^"]*"), "kind": "boss", "label": (\'[^\']*\'|"[^"]*"), "boss": \'([^\']+)\', "boss_name": (\'[^\']*\'|"[^"]*")'%mid)
mm=r.search(s); old=mm.group(4); slug='%s-%s'%(mid,re.sub(r'[^a-z0-9]+','-',name.lower()).strip('-')[:28])
new=mm.group(0).replace(mm.group(1),repr(name),1).replace(mm.group(5),repr(name)).replace("'%s'"%old,"'%s'"%slug)
new=new.replace('"label": '+mm.group(3),'"label": '+repr('Defeat '+name))
s=s.replace(mm.group(0),new).replace("'%s':"%old,"'%s':"%slug)
open(p,'w').write(s); print(old,'->',slug,name)
