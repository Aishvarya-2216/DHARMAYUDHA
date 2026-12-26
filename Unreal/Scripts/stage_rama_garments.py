"""Stage upgraded saffron cloth and gold ornament textures for original Rama."""
import json, struct, io
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "fighters/Rama_Kodanda_Arrow_Mobile.glb"
OUTPUT = ROOT / "Unreal/Intermediate/RamaGarments"

with SOURCE.open("rb") as glb:
    glb.read(12)
    length, kind = struct.unpack("<II", glb.read(8))
    assert kind == 0x4E4F534A
    document = json.loads(glb.read(length))
    length, kind = struct.unpack("<II", glb.read(8))
    assert kind == 0x004E4942
    data = glb.read(length)


def image(info):
    view = document["bufferViews"][document["images"][document["textures"][info["index"]]["source"]]["bufferView"]]
    offset = view.get("byteOffset", 0)
    return Image.open(io.BytesIO(data[offset:offset + view["byteLength"]])).convert("RGB")


def save(name, img):
    img.save(OUTPUT / (name + ".png"))


OUTPUT.mkdir(parents=True, exist_ok=True)

# tex0 = Rama_Physically_Based_Surface baseColor -> saffron cloth + skin
base = image(document["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"])
arr = np.asarray(base, dtype=np.float32) / 255.0
r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]
luminance = 0.299 * r + 0.587 * g + 0.114 * b
# keep near-black (transparent bg) untouched
bg = luminance < 0.06
# saffron/orange cloth mask: red dominant, mid brightness
saffron = (r > g + 0.10) & (r > b + 0.15) & (luminance > 0.10)
rich_saffron = np.stack([
    np.clip(r * 1.05 + 0.06, 0, 1),
    np.clip(g * 0.92 + 0.04, 0, 1),
    np.clip(b * 0.55, 0, 1),
], axis=2)
arr = np.where(saffron[..., None], rich_saffron, arr)
arr = np.where(bg[..., None], np.zeros_like(arr), arr)
save("T_Rama_Saffron_Cloth", Image.fromarray(np.uint8(np.round(np.clip(arr, 0, 1) * 255))))

# tex7 = blinn1 baseColor -> dark saffron/gold ornaments
orn = image(document["materials"][2]["pbrMetallicRoughness"]["baseColorTexture"])
arr2 = np.asarray(orn, dtype=np.float32) / 255.0
r2, g2, b2 = arr2[..., 0], arr2[..., 1], arr2[..., 2]
lum2 = 0.299 * r2 + 0.587 * g2 + 0.114 * b2
gold = np.stack([
    np.clip(r2 * 1.02 + 0.08, 0, 1),
    np.clip(g2 * 1.25 + 0.10, 0, 1),
    np.clip(b2 * 0.60 + 0.05, 0, 1),
], axis=2)
orn_mask = lum2 > 0.15
arr2 = np.where(orn_mask[..., None], gold, arr2)
save("T_Rama_Gold_Ornament", Image.fromarray(np.uint8(np.round(np.clip(arr2, 0, 1) * 255))))

print("Staged Rama saffron cloth + gold ornament textures at", OUTPUT)
