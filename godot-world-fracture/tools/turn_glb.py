import json, struct, sys, math
# turn a GLB half a turn about Y: wrap every scene root in a node rotated 180 degrees
for path in sys.argv[1:]:
    b = open(path, 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + n])
    rest = b[20 + n:]
    sc = j['scenes'][j.get('scene', 0)]
    j['nodes'].append({ 'name': 'Turn180', 'rotation': [0, 1, 0, 0], 'children': sc['nodes'] })
    sc['nodes'] = [len(j['nodes']) - 1]
    js = json.dumps(j, separators=(',', ':')).encode()
    js += b' ' * ((4 - len(js) % 4) % 4)
    out = b[:12] + struct.pack('<I', len(js)) + b'JSON' + js + rest
    out = out[:8] + struct.pack('<I', len(out)) + out[12:]
    open(path, 'wb').write(out)
    print('turned', path)
