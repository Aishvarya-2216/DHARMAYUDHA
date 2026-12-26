from pathlib import Path
from PIL import Image
import numpy as np

def load(p):
    return np.asarray(Image.open(p).convert("RGB"), dtype=np.float32) / 255.0

def analyze(name, p):
    arr = load(p)
    h, w, _ = arr.shape
    mean = arr.reshape(-1, 3).mean(axis=0)
    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]
    # saffron: strong red-orange, lowish blue, decent green
    saffron = (r > 0.45) & (r > b + 0.12) & (g > r * 0.45) & (g < r * 1.25)
    # gold/bright warm: bright warm
    gold = (r > 0.6) & (g > 0.45) & (b < r * 0.75)
    # skin: mid warm
    skin = (r > 0.35) & (r > b + 0.08) & (g > b) & (g < r * 1.15)
    # non-black content
    bright = (r + g + b) / 3.0 > 0.08
    print("=== %s (%dx%d) ===" % (Path(p).name, w, h))
    print("  mean RGB(0-255):", tuple(np.round(mean * 255).astype(int)))
    print("  saffron frac: %.4f  gold frac: %.4f  skin frac: %.4f  lit frac: %.4f"
          % (saffron.mean(), gold.mean(), skin.mean(), bright.mean()))

analyze("RamaFullBody NEW", "Unreal/Saved/Screenshots/RamaFullBody.png")
analyze("RamaFace NEW", "Unreal/Saved/Screenshots/RamaFace.png")
analyze("RamaBrahmastra NEW", "Unreal/Saved/Screenshots/RamaBrahmastra.png")
analyze("RavanaFullBody NEW", "Unreal/Saved/Screenshots/RavanaFullBody.png")
