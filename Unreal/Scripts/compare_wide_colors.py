from pathlib import Path
from PIL import Image
import numpy as np

def load(p):
    im = Image.open(p).convert("RGB")
    return np.asarray(im, dtype=np.float32) / 255.0

def stats(name, p):
    arr = load(p)
    mean = arr.reshape(-1, 3).mean(axis=0)
    print("%-40s mean RGB = %s  (0-255: %s)" % (name, np.round(mean, 3), tuple(np.round(mean * 255).astype(int))))
    return arr

new = "Unreal/Saved/Screenshots/WideLanka.png"
kod = "Unreal/Build/phase12-kodanda-widelanka-after.png"
orig = "Unreal/Build/phase12-original-widelanka-before.png"

a = stats("WideLanka NEW (kodanda+garments)", new)
b = stats("WideLanka kodanda-only", kod)
c = stats("WideLanka original before", orig)

print("\nDiff NEW vs kodanda-only (garment effect):")
d = np.abs(a - b)
print("  mean abs diff:", np.round(d.mean(), 4), "  max:", np.round(d.max(), 3))

print("\nDiff kodanda-only vs original (bow-only effect):")
d2 = np.abs(b - c)
print("  mean abs diff:", np.round(d2.mean(), 4))

# Warmer/saffron detection: red vs blue in the new wide shot
r, g, bl = a[..., 0], a[..., 1], a[..., 2]
warm = (r > bl + 0.05) & (r > 0.35)
print("\nNEW warm (R>B+0.05, R>0.35) pixel fraction:", round(float(warm.mean()), 4))
warm2 = (r > bl + 0.05) & (r > 0.35)
print("OLD warm pixel fraction:", round(float(warm2.mean()), 4))
