import json, struct, sys

p = sys.argv[1]
with open(p, 'rb') as f:
    magic, version, length = struct.unpack('<4sII', f.read(12))
    offset = 12
    chunks = []
    while offset < length:
        clen, ctype = struct.unpack('<II', f.read(8))
        data = f.read(clen)
        chunks.append((ctype, data))
        offset += 8 + clen

print('CHUNKS', [(hex(t), len(d)) for t, d in chunks])
g = None
for t, d in chunks:
    if t == 0x4E4F534A:
        g = json.loads(d.decode('utf-8').rstrip('\x00'))
        break
print('MESHES', len(g.get('meshes', [])))
for i, m in enumerate(g.get('meshes', [])):
    print('MESH', i, m.get('name'), [pr.get('attributes') for pr in m.get('primitives', [])])
print('NODES', len(g.get('nodes', [])))
for i, n in enumerate(g.get('nodes', [])):
    if 'ico' in str(n).lower():
        print('ICO_NODE', i, n)
print('SCENE', g.get('scenes'))
print('EXTENSIONS', g.get('extensionsUsed'))