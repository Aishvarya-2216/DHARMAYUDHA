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

for path in sys.argv[1:]:
    g = read_glb(path)
    nodes = g.get('nodes', [])
    bones = [n.get('name','') for n in nodes if n.get('name','').startswith('mixamorig') or n.get('name','').startswith('Ravana_Head')]
    heads = [n.get('name') for n in nodes if 'Head' in n.get('name','') or 'Crown' in n.get('name','') or 'TenHead' in n.get('name','')]
    print("%s -> total_nodes=%d bones=%d" % (path, len(nodes), len(bones)))
    print("   head/crown/tenhead nodes:", heads)
