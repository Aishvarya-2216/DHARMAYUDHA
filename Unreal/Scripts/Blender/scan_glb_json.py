import json, struct, sys

p = sys.argv[1]
with open(p, 'rb') as f:
    magic, version, length = struct.unpack('<4sII', f.read(12))
    clen, ctype = struct.unpack('<II', f.read(8))
    data = f.read(clen)
    g = json.loads(data.decode('utf-8').rstrip('\x00'))

print('top keys', list(g.keys()))


def walk(o, path=''):
    if isinstance(o, dict):
        for k, v in o.items():
            if 'ico' in str(k).lower() or ('ico' in str(v).lower() and not isinstance(v, (dict, list))):
                print('MATCH', path + '/' + str(k), repr(v)[:300])
            walk(v, path + '/' + str(k))
    elif isinstance(o, list):
        for i, v in enumerate(o):
            walk(v, path + f'/{i}')


walk(g)
print('scene nodes', g['scenes'][0]['nodes'])
print('asset', g.get('asset'))
print('extensionsUsed', g.get('extensionsUsed'))