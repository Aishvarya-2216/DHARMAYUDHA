"""Apply staged saffron cloth and gold ornament textures to original Rama materials (MaterialInstanceConstant)."""
from pathlib import Path

import unreal as ue

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()
edit = ue.MaterialEditingLibrary
folder = "/Game/Fighters/Rama/Rama/Textures"
project = Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir()))
staged = project / "Intermediate/RamaGarments"

MATS = [
    ("/Game/Fighters/Rama/Rama/Materials/Rama_Physically_Based_Surface", "T_Rama_Saffron_Cloth"),
    ("/Game/Fighters/Rama/Rama/Materials/blinn1", "T_Rama_Gold_Ornament"),
]


def import_texture(name):
    task = ue.AssetImportTask()
    task.filename = str(staged / (name + ".png"))
    task.destination_path = folder
    task.automated = task.replace_existing = True
    tools.import_asset_tasks([task])
    texture, = task.get_objects()
    texture.set_editor_property("max_texture_size", 1024)
    texture.set_editor_property("srgb", True)
    assert library.save_loaded_asset(texture, False)
    return texture


import re


def param_name(p):
    info = p.to_dict().get("parameter_info")
    name = getattr(info, "name", None)
    if name:
        return str(name)
    m = re.search(r"name:\s*\"([^\"]+)\"", str(info))
    return m.group(1) if m else ""


def discover_tex_param_names(mat_path):
    mi = library.load_asset(mat_path)
    assert mi, mat_path
    names = {}
    for p in mi.get_editor_property("TextureParameterValues") or []:
        value = p.to_dict().get("parameter_value")
        names[param_name(p)] = value.get_path_name() if value is not None else "None"
    return names


for mat_path, tex_name in MATS:
    names = discover_tex_param_names(mat_path)
    ue.log("DHARMA tex params on %s: %s" % (mat_path, names))

saffron = import_texture("T_Rama_Saffron_Cloth")
gold = import_texture("T_Rama_Gold_Ornament")


def apply_parameter(mat_path, param_name_, texture):
    mi = library.load_asset(mat_path)
    assert mi, mat_path
    values = mi.get_editor_property("TextureParameterValues") or []
    found = False
    for i, p in enumerate(values):
        if param_name(p) == param_name_:
            p.parameter_value = texture
            values[i] = p
            found = True
            break
    assert found, "param %s not on %s: %s" % (param_name_, mat_path, [param_name(p) for p in values])
    mi.set_editor_property("TextureParameterValues", values)
    assert library.save_loaded_asset(mi, False)
    ue.log("DHARMA set %s param '%s' = %s" % (mat_path, param_name_, texture.get_name()))


for mat_path, tex_name in MATS:
    names = discover_tex_param_names(mat_path)
    texture = saffron if tex_name == "T_Rama_Saffron_Cloth" else gold
    target = None
    for name in names:
        nl = name.lower()
        if "basecolor" in nl or "albedo" in nl or "diffuse" in nl:
            target = name
            break
    assert target, "no basecolor param on %s: %s" % (mat_path, names)
    apply_parameter(mat_path, target, texture)

ue.log("DHARMA ORIGINAL RAMA saffron cloth + gold ornaments applied")
