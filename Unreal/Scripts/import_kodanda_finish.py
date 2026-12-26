"""Apply the upgraded Kodanda finish to the original animated Rama."""
from pathlib import Path

import unreal as ue

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()
edit = ue.MaterialEditingLibrary
folder = "/Game/Fighters/Rama/KodandaFinish"
project = Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir()))
staged = project / "Intermediate/KodandaFinish"
material_name = "M_Kodanda_Gold"
material_path = f"{folder}/{material_name}"
material = library.load_asset(material_path) if library.does_asset_exist(material_path) else tools.create_asset(
    material_name, folder, ue.Material, ue.MaterialFactoryNew()
)
assert material
edit.delete_all_material_expressions(material)
edit.set_material_usage(material, ue.MaterialUsage.MATUSAGE_SKELETAL_MESH)
material.set_editor_property("two_sided", True)

for index, (suffix, sampler, outputs) in enumerate((
    ("Base", ue.MaterialSamplerType.SAMPLERTYPE_COLOR, {"RGB": ue.MaterialProperty.MP_BASE_COLOR}),
    ("ORM", ue.MaterialSamplerType.SAMPLERTYPE_MASKS, {
        "R": ue.MaterialProperty.MP_AMBIENT_OCCLUSION,
        "G": ue.MaterialProperty.MP_ROUGHNESS,
        "B": ue.MaterialProperty.MP_METALLIC,
    }),
    ("Normal", ue.MaterialSamplerType.SAMPLERTYPE_NORMAL, {"RGB": ue.MaterialProperty.MP_NORMAL}),
    ("Emissive", ue.MaterialSamplerType.SAMPLERTYPE_COLOR, {"RGB": ue.MaterialProperty.MP_EMISSIVE_COLOR}),
)):
    task = ue.AssetImportTask()
    task.filename = str(staged / f"T_Kodanda_Gold_{suffix}.png")
    task.destination_path = folder
    task.automated = task.replace_existing = True
    tools.import_asset_tasks([task])
    texture, = task.get_objects()
    texture.set_editor_property("max_texture_size", 1024)
    if suffix == "ORM":
        texture.set_editor_property("compression_settings", ue.TextureCompressionSettings.TC_MASKS)
        texture.set_editor_property("srgb", False)
    if suffix == "Normal":
        texture.set_editor_property("compression_settings", ue.TextureCompressionSettings.TC_NORMALMAP)
        texture.set_editor_property("srgb", False)
        texture.set_editor_property("flip_green_channel", True)
    assert library.save_loaded_asset(texture, False), suffix
    sample = edit.create_material_expression(material, ue.MaterialExpressionTextureSample, -380, 220 * index)
    sample.set_editor_property("texture", texture)
    sample.set_editor_property("sampler_type", sampler)
    for channel, prop in outputs.items():
        assert edit.connect_material_property(sample, channel, prop), (suffix, channel)

edit.recompile_material(material)
assert library.save_loaded_asset(material, False)
fighter = ue.load_asset("/Game/Fighters/Rama/Rama/SkeletalMeshes/Rama")
materials = list(fighter.get_editor_property("materials"))
slots = [slot for slot in materials if str(slot.get_editor_property("material_slot_name")) == "initialShadingGroup"]
assert len(slots) == 1, [str(slot.get_editor_property("material_slot_name")) for slot in materials]
slots[0].set_editor_property("material_interface", material)
fighter.set_editor_property("materials", materials)
assert library.save_loaded_asset(fighter, False)
ue.log(f"DHARMA ORIGINAL RAMA bow finish applied: {material.get_path_name()}")
