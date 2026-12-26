"""Recolor the green inlay in the original bow textures using the reference palette."""
import io
import json
from pathlib import Path
import struct

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "fighters/Rama_Kodanda_Arrow_Mobile.glb"
OUTPUT = ROOT / "Unreal/Intermediate/KodandaFinish"

with SOURCE.open("rb") as glb:
    glb.read(12)
    length, kind = struct.unpack("<II", glb.read(8))
    assert kind == 0x4E4F534A
    document = json.loads(glb.read(length))
    length, kind = struct.unpack("<II", glb.read(8))
    assert kind == 0x004E4942
    data = glb.read(length)

bow = next(material for material in document["materials"] if material["name"] == "initialShadingGroup")


def image(info):
    view = document["bufferViews"][document["images"][document["textures"][info["index"]]["source"]]["bufferView"]]
    offset = view.get("byteOffset", 0)
    output = Image.open(io.BytesIO(data[offset:offset + view["byteLength"]])).convert("RGB")
    output.thumbnail((2048, 2048), Image.Resampling.LANCZOS)
    return output


def save(name, values):
    Image.fromarray(np.uint8(np.round(np.clip(values, 0, 1) * 255))).save(OUTPUT / f"{name}.png")


OUTPUT.mkdir(parents=True, exist_ok=True)
pbr = bow["pbrMetallicRoughness"]
base = image(pbr["baseColorTexture"])
colors = np.asarray(base, dtype=np.float32) / 255
red, green, blue = colors.transpose(2, 0, 1)
mask = np.clip((green - np.maximum(red, blue) - .035) / .18, 0, 1)[..., None]
shade = np.clip(green * .86 + .12, 0, 1)[..., None]
gold = shade * np.array([1, .75, .34], dtype=np.float32)
save("T_Kodanda_Gold_Base", colors * (1 - mask) + gold * mask)
surface = image(pbr["metallicRoughnessTexture"]).resize(base.size, Image.Resampling.LANCZOS)
packed = np.asarray(surface, dtype=np.float32) / 255
metal_finish = packed.copy()
metal_finish[..., 1] = .40
metal_finish[..., 2] = .76
save("T_Kodanda_Gold_ORM", packed * (1 - mask) + metal_finish * mask)
emissive = image(bow["emissiveTexture"]).resize(base.size, Image.Resampling.LANCZOS)
glow = np.asarray(emissive, dtype=np.float32) / 255
warm_glow = glow.max(axis=2, keepdims=True) * np.array([.18, .095, .024], dtype=np.float32)
save("T_Kodanda_Gold_Emissive", glow * (1 - mask) + warm_glow * mask)
image(bow["normalTexture"]).save(OUTPUT / "T_Kodanda_Gold_Normal.png")
print(f"Adjusted inlay in {np.count_nonzero(mask):,} pixels at {base.width}×{base.height}.")
