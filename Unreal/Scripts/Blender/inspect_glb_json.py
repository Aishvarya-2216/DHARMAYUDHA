import json, struct, sys

path = sys.argv[1]
with open(path, 'rb') as f:
    magic, version, length = struct.unpack('<4sII', f.read(12))
    assert magic == b'glTF'
    chunk_len, chunk_type = struct.unpack('<II', f.read(8))
    data = f.read(chunk_len)
    if chunk_type == 0x4E4F534A:
        gltf = json.loads(data.decode('utf-8').rstrip('\x00'))
    else:
        gltf = {}
print('NODES', len(gltf.get('nodes', [])))
for i, n in enumerate(gltf.get('nodes', [])):
    if 'Icosphere' in n.get('name', ''):
        print('ICOSPHARE_NODE', i, n)
print('MESHES', len(gltf.get('meshes', [])))
for i, m in enumerate(gltf.get('meshes', [])):
    if 'Icosphere' in m.get('name', ''):
        print('ICOSPHARE_MESH', i, m)
print('SCENES', gltf.get('scenes'))
print('NODES_NAMES', [n.get('name') for n in gltf.get('nodes', [])])