import json, struct
from pathlib import Path
p = Path('fighters/Rama_Kodanda_Arrow_Mobile.glb')
with p.open('rb') as f:
    f.read(12)
    length, kind = struct.unpack('<II', f.read(8))
    assert kind == 0x4E4F534A
    doc = json.loads(f.read(length))
    length, kind = struct.unpack('<II', f.read(8))
    assert kind == 0x004E4942
    data = f.read(length)
print('=== MATERIALS ===')
for m in doc['materials']:
    print(m['name'])
    pbr = m.get('pbrMetallicRoughness', {})
    print('  baseColorTexture:', pbr.get('baseColorTexture', {}).get('index'))
    print('  emissiveTexture:', m.get('emissiveTexture', {}).get('index'))
    print('  normalTexture:', m.get('normalTexture', {}).get('index'))
    print('  metallicRoughnessTexture:', pbr.get('metallicRoughnessTexture', {}).get('index'))
print('=== TEXTURES ===')
for i, t in enumerate(doc['textures']):
    src = t['source']
    img = doc['images'][src]
    uri = img.get('uri', 'embedded')
    print('  tex idx %d source %d uri=%s' % (i, src, uri))
print('=== IMAGES ===')
for i, img in enumerate(doc['images']):
    print('  img idx %d uri=%s' % (i, img.get('uri', 'embedded')))
