import json, struct, io
from pathlib import Path
from PIL import Image

p = Path('fighters/Rama_Kodanda_Arrow_Mobile.glb')
with p.open('rb') as f:
    f.read(12)
    length, kind = struct.unpack('<II', f.read(8))
    assert kind == 0x4E4F534A
    doc = json.loads(f.read(length))
    length, kind = struct.unpack('<II', f.read(8))
    assert kind == 0x004E4942
    data = f.read(length)

out = Path('Unreal/Intermediate/RamaTextures')
out.mkdir(parents=True, exist_ok=True)

for i, img in enumerate(doc['images']):
    bv = doc['bufferViews'][img['bufferView']]
    offset = bv.get('byteOffset', 0)
    im = Image.open(io.BytesIO(data[offset:offset + bv['byteLength']])).convert('RGB')
    im.save(out / ('Rama_tex%d.png' % i))
    print('saved Rama_tex%d.png %dx%d' % (i, im.width, im.height))
