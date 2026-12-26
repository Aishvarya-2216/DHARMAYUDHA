import json, struct, sys

p = sys.argv[1]
with open(p, 'rb') as f:
    magic, version, length = struct.unpack('<4sII', f.read(12))
    clen, ctype = struct.unpack('<II', f.read(8))
    g = json.loads(f.read(clen).decode('utf-8').rstrip('\x00'))

meshes = g.get('meshes', [])
nodes = g.get('nodes', [])
print('meshes', len(meshes), 'nodes', len(nodes))
for i, n in enumerate(nodes):
    mi = n.get('mesh')
    if mi is not None and (not isinstance(mi, int) or mi < 0 or mi >= len(meshes)):
        print('BAD_MESH_NODE', i, n)
    if 'mesh' in n and not isinstance(n.get('mesh'), int):
        print('NONINT_MESH_NODE', i, n)
print('scene', g.get('scenes'))
print('extensionsUsed', g.get('extensionsUsed'))
print('extensionsRequired', g.get('extensionsRequired'))