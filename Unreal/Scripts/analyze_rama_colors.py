from pathlib import Path
from PIL import Image
import numpy as np
from collections import Counter

out = Path('Unreal/Intermediate/RamaTextures')
for i in range(10):
    p = out / ('Rama_tex%d.png' % i)
    if not p.exists():
        continue
    im = Image.open(p).convert('RGB')
    arr = np.asarray(im.resize((120, 120)), dtype=np.float32) / 255.0
    pixels = arr.reshape(-1, 3)
    # dominant color
    cnt = Counter(map(tuple, np.round(pixels * 20).astype(int)))
    top = cnt.most_common(6)
    print('=== tex%d %dx%d ===' % (i, im.width, im.height))
    for color, count in top:
        rgb = np.array(color) / 20.0
        print('   %5d  RGB(%.2f,%.2f,%.2f)  %s' % (count, rgb[0], rgb[1], rgb[2], tuple(np.round(rgb*255).astype(int))))
