"""Run in the Unreal Editor Python commandlet."""
from pathlib import Path
import os

import unreal as ue

project = Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir()))
assets = ue.AssetToolsHelpers.get_asset_tools()
library = ue.EditorAssetLibrary


def import_asset(source, path, name=None):
    task = ue.AssetImportTask()
    task.filename = str(source)
    task.destination_path = path
    if name:
        task.destination_name = name
    task.automated = True
    task.replace_existing = True
    task.save = True
    assets.import_asset_tasks([task])
    return task.get_objects()


def material(name, color, roughness, metallic=0, emissive=None, floor=False):
    path = "/Game/Lanka/Materials"
    obj = library.load_asset(f"{path}/{name}") if library.does_asset_exist(f"{path}/{name}") else None
    if not obj:
        obj = assets.create_asset(name, path, ue.Material, ue.MaterialFactoryNew())
    edit = ue.MaterialEditingLibrary
    edit.delete_all_material_expressions(obj)
    if floor:
        uv = edit.create_material_expression(obj, ue.MaterialExpressionTextureCoordinate, -1100, 0)
        uv.set_editor_property("u_tiling", 14.0)
        uv.set_editor_property("v_tiling", 7.0)
        for texture, prop, sampler, y in (
            ("StoneDiffuse", ue.MaterialProperty.MP_BASE_COLOR, ue.MaterialSamplerType.SAMPLERTYPE_COLOR, 0),
            ("StoneNormal", ue.MaterialProperty.MP_NORMAL, ue.MaterialSamplerType.SAMPLERTYPE_NORMAL, 280),
        ):
            node = edit.create_material_expression(obj, ue.MaterialExpressionTextureSample, -750, y)
            node.set_editor_property("texture", library.load_asset("/Game/Lanka/Textures/" + texture))
            node.set_editor_property("sampler_type", sampler)
            edit.connect_material_expressions(uv, "", node, "UVs")
            edit.connect_material_property(node, "RGB", prop)
    elif not emissive:
        node = edit.create_material_expression(obj, ue.MaterialExpressionConstant3Vector, -550, 0)
        node.set_editor_property("constant", ue.LinearColor(*color))
        edit.connect_material_property(node, "", ue.MaterialProperty.MP_BASE_COLOR)
    for val, prop, y in ((roughness, ue.MaterialProperty.MP_ROUGHNESS, 250),
                         (metallic, ue.MaterialProperty.MP_METALLIC, 400)):
        node = edit.create_material_expression(obj, ue.MaterialExpressionConstant, -550, y)
        node.set_editor_property("r", val)
        edit.connect_material_property(node, "", prop)
    if emissive:
        obj.set_editor_property("shading_model", ue.MaterialShadingModel.MSM_UNLIT)
        node = edit.create_material_expression(obj, ue.MaterialExpressionVectorParameter, -550, 0)
        node.set_editor_property("parameter_name", "Glow")
        node.set_editor_property("default_value", ue.LinearColor(*emissive))
        edit.connect_material_property(node, "", ue.MaterialProperty.MP_EMISSIVE_COLOR)
    # Cooking compiles the saved material graph.
    library.save_loaded_asset(obj)


for name, required in (
    ("Rama", ("Fighting_Idle", "Standing_Draw_Arrow", "Lead_Jab")),
    ("Ravana", ("Fighting_Idle", "Great_Sword_Casting", "Sword_Ready_Preview")),
):
    root = "/Game/Fighters/" + name
    if os.environ.get("DHARMA_STAGE_ONLY"):
        continue
    objects = import_asset(project / "Intermediate" / "Fighters" / (name + ".glb"), root)
    if not any(isinstance(obj, ue.SkeletalMesh) for obj in objects):
        raise RuntimeError("Missing skeletal mesh for " + name)
    animations = [obj.get_name() for obj in objects if isinstance(obj, ue.AnimSequence)]
    for clip in required:
        if not any(clip.lower() in anim.lower() for anim in animations):
            raise RuntimeError(f"Missing {name} clip {clip}, imported {animations}")
    for obj in objects:
        if isinstance(obj, ue.Texture2D):
            obj.set_editor_property("max_texture_size", 2048)
            library.save_loaded_asset(obj)
    ue.log("DHARMA IMPORT %s %s" % (name, [obj.get_path_name() for obj in objects]))

textures = "/Game/Lanka/Textures"
import_asset(project.parent / "diff.jpg", textures, "StoneDiffuse")
for texture in import_asset(project.parent / "nor_gl.jpg", textures, "StoneNormal"):
    texture.set_editor_property("compression_settings", ue.TextureCompressionSettings.TC_NORMALMAP)
    texture.set_editor_property("srgb", False)
    texture.set_editor_property("flip_green_channel", True)
    library.save_loaded_asset(texture)
material("Courtyard", (0, 0, 0), 0.72, floor=True)
material("Basalt", (0.085, 0.049, 0.035), 0.9)
material("Sandstone", (0.24, 0.115, 0.062), 0.83)
material("Gold", (0.44, 0.235, 0.08), 0.43, 0.56)
material("Obsidian", (0.035, 0.027, 0.035), 0.78)
material("Ember", (0, 0, 0), 0.5, emissive=(3.8, 0.44, 0.045))
material("Water", (0, 0, 0), 0.5, emissive=(0.14, 1.5, 3.7))
if not library.does_asset_exist("/Game/Lanka/Effects/ImpactDust"):
    library.make_directory("/Game/Lanka/Effects")
    template = ue.load_object(None, "/Niagara/DefaultAssets/Templates/Systems/RadialBurst.RadialBurst")
    if template:
        effect = assets.duplicate_asset("ImpactDust", "/Game/Lanka/Effects", template)
        library.save_loaded_asset(effect)
    else:
        ue.log_warning("Radial burst template unavailable. Native impact sparks remain active.")
if not library.does_asset_exist("/Game/Lanka/Lanka"):
    ue.get_editor_subsystem(ue.LevelEditorSubsystem).new_level("/Game/Lanka/Lanka")
ue.log("DHARMA CONTENT READY")
