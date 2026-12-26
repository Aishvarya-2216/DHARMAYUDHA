import json, struct, sys

def read_glb(path):
    with open(path, 'rb') as f:
        data = f.read()
    off = 12
    json_chunk = None
    while off < len(data):
        clen, ctype = struct.unpack('<II', data[off:off+8])
        off += 8
        chunk = data[off:off+clen]
        off += clen
        if ctype == 0x4E4F534A:
            json_chunk = json.loads(chunk.decode('utf-8').rstrip(' \t\r\n\x00'))
    return json_chunk

path = sys.argv[1]
g = read_glb(path)
nodes = g.get('nodes', [])
meshes = g.get('meshes', [])
scenes = g.get('scenes', [])
root = scenes[0].get('nodes', []) if scenes else []
print("FILE:", path)
print("nodes:", len(nodes), "meshes:", len(meshes), "scenes:", len(scenes), "roots:", root)
print("\n--- ALL NODES (idx | name | translation | mesh | skin | children) ---")
for i, n in enumerate(nodes):
    t = tuple(round(x, 4) for x in n.get('translation', [0, 0, 0]))
    r = tuple(round(x, 4) for x in n.get('rotation', [0, 0, 0, 1]))
    m = n.get('mesh')
    s = n.get('skin')
    ch = n.get('children', [])
    flags = []
    if m is not None: flags.append("mesh=%d:%s" % (m, meshes[m].get('name')))
    if s is not None: flags.append("skin=%d" % s)
    print(f"[{i:2}] {n.get('name','?'):45s} t={t} r={r} {' '.join(flags)} ch={ch}")

print("\n--- MESH PRIMITIVE COUNTS / MATERIAL ---")
for mi, m in enumerate(meshes):
    for pi, p in enumerate(m.get('primitives', [])):
        attrs = p.get('attributes', {})
        pos = attrs.get('POSITION')
        cnt = None
        if pos is not None:
            for a in g.get('accessors', []):
                if a.get('count') is not None and a.get('bufferView') is not None:
                    pass
        print(f"mesh[{mi}] {m.get('name')!r} prim{pi} attrs={list(attrs.keys())} mat={p.get('material')}")
