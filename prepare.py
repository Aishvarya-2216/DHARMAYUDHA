"""Keep hidden weapon nodes invertible when Godot decomposes animated transforms."""
import json, struct
from pathlib import Path
for path in Path('originals').glob('*.glb'):
    raw = path.read_bytes()
    end = 20 + struct.unpack_from('<I',raw,12)[0]
    doc = json.loads(raw[20:end])
    data = bytearray(raw[end+8:])
    for node in doc['nodes']:
        if node.get('scale') == [0,0,0]:
            node['scale'] = [0.0001]*3
    for anim in doc['animations']:
        for channel in anim['channels']:
            if channel['target']['path'] != 'scale':
                continue
            acc = doc['accessors'][anim['samplers'][channel['sampler']]['output']]
            view = doc['bufferViews'][acc['bufferView']]
            for i in range(acc['count']):
                offset = view.get('byteOffset',0)+acc.get('byteOffset',0)+i*view.get('byteStride',12)
                if struct.unpack_from('<3f',data,offset)==(0,0,0):
                    struct.pack_into('<3f',data,offset,*([0.0001]*3))
    header = json.dumps(doc,separators=(',',':')).encode()
    header += b' '*(-len(header)%4)
    Path('fighters',path.name).write_bytes(raw[:8]+struct.pack('<II',28+len(header)+len(data),len(header))+b'JSON'+header+raw[end:end+8]+data)
