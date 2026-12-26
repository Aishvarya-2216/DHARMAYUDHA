"""Stage selected authorized surface maps without rewriting downloaded archives."""
import io
from pathlib import Path
import zipfile
from PIL import Image

OUT = Path(__file__).resolve().parents[1] / "Intermediate/MetaHumanMaterials"
ROOT = Path.home() / "Downloads"
MATERIALS = {
    "Leather": ("brown_leather_4k.blend.zip", {"Base": "albedo", "Roughness": "_rough_", "NormalGL": "_nor_gl_"}),
    "Fabric": ("Fabric065_4K-JPG.zip", {"Base": "_Color", "Roughness": "_Roughness", "Normal": "_NormalDX"}),
    "Chainmail": ("Chainmail004_4K-JPG.zip", {"Base": "_Color", "Roughness": "_Roughness",
                                             "Normal": "_NormalDX", "Metalness": "_Metalness"}),
    "BlackMetal": ("Metal064_4K-JPG.zip", {"Base": "_Color", "Roughness": "_Roughness",
                                         "Normal": "_NormalDX", "Metalness": "_Metalness"}),
}


def stage():
    for name, (archive, maps) in MATERIALS.items():
        target = OUT / name
        target.mkdir(parents=True, exist_ok=True)
        with zipfile.ZipFile(ROOT / archive) as bundle:
            for role, suffix in maps.items():
                member, = [item for item in bundle.namelist()
                           if suffix in Path(item).stem and Path(item).suffix.lower() in (".jpg", ".png", ".exr")]
                data = bundle.read(member)
                if Path(member).suffix == ".exr":
                    (target / f"{role}.exr").write_bytes(data)
                else:
                    with Image.open(io.BytesIO(data)) as image:
                        image.thumbnail((2048, 2048), Image.Resampling.LANCZOS)
                        image.save(target / f"{role}.png")
                print(name, role, member)


if __name__ == "__main__":
    stage()
