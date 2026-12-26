import json, struct, sys, os

root = sys.argv[1]
hits = []
for dirpath, dirs, files in os.walk(root):
    for fn in files:
        if not fn.lower().endswith('.glb'):
            continue
        p = os.path.join(dirpath, fn)
        try:
            with open(p, 'rb') as f:
                magic, version, length = struct.unpack('<4sII', f.read(12))
                if magic != b'glTF':
                    continue
                clen, ctype = struct.unpack('<II', f.read(8))
                if ctype != 0x4E4F534A:
                    continue
                g = json.loads(f.read(clen).decode('utf-8').rstrip('\x00'))
        except Exception as e:
            print('ERR', p, e)
            continue
        names = [n.get('name', '') for n in g.get('nodes', [])] + [m.get('name', '') for m in g.get('meshes', [])]
        if any('icosphere' in n.lower() for n in names):
            hits.append((p, [n for n in names if 'icosphere' in n.lower()]))
print('FILES', sum(len(files) for _, _, files in os.walk(root)))
print('HITS', len(hits))
for p, names in hits:
    print('HIT', p, names)