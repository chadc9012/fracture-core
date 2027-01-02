import json,sys
t=json.load(open(sys.argv[1]))[0]['text']
t=json.loads(t[:t.rindex('"')+1]) if t.startswith('"') else t
d,_=json.JSONDecoder().raw_decode(t[t.index('{"ms"'):])
for r,s,x in d['ms']: print(r,s,len(x),repr(x[:50]))
p='/home/claude/fracture-core/docs/story/fracture-descent/'+(sys.argv[2] if len(sys.argv)>2 else 'conv-14.txt')
head=open(p).read().split('---\n',1)[0]+'---\n'
open(p,'w').write(head+''.join('=====ROLE:%s\n%s\n'%(r,x) for r,s,x in d['ms'] if s=='finished_successfully'))
