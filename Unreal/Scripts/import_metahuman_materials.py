"""Import selected PBR maps and create reusable wearable materials."""
from pathlib import Path
import unreal as ue

root = "/Game/MetaHumans/WearableMaterials"
library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()
edit = ue.MaterialEditingLibrary
project = Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir()))
staged = project / "Intermediate/MetaHumanMaterials"
for directory in sorted(staged.iterdir()):
    path = root + "/" + directory.name
    material_path = path + "/M_" + directory.name
    material = library.load_asset(material_path) if library.does_asset_exist(material_path) else tools.create_asset(
        "M_" + directory.name, path, ue.Material, ue.MaterialFactoryNew())
    edit.delete_all_material_expressions(material)
    edit.set_material_usage(material, ue.MaterialUsage.MATUSAGE_SKELETAL_MESH)
    for index, file in enumerate(sorted(directory.iterdir())):
        role = file.stem
        task = ue.AssetImportTask()
        task.filename = str(file)
        task.destination_path = path
        task.automated = task.replace_existing = task.save = True
        tools.import_asset_tasks([task])
        texture, = task.get_objects()
        texture.set_editor_property("max_texture_size", 2048)
        if role.startswith("Normal"):
            texture.set_editor_property("compression_settings", ue.TextureCompressionSettings.TC_NORMALMAP)
            texture.set_editor_property("srgb", False)
            texture.set_editor_property("flip_green_channel", role == "NormalGL")
            sampler = ue.MaterialSamplerType.SAMPLERTYPE_NORMAL
            prop, channel = ue.MaterialProperty.MP_NORMAL, "RGB"
        elif role == "Base":
            sampler = ue.MaterialSamplerType.SAMPLERTYPE_COLOR
            prop, channel = ue.MaterialProperty.MP_BASE_COLOR, "RGB"
        else:
            texture.set_editor_property("compression_settings", ue.TextureCompressionSettings.TC_MASKS)
            texture.set_editor_property("srgb", False)
            sampler = ue.MaterialSamplerType.SAMPLERTYPE_MASKS
            prop = ue.MaterialProperty.MP_METALLIC if role == "Metalness" else ue.MaterialProperty.MP_ROUGHNESS
            channel = "R"
        library.save_loaded_asset(texture)
        sample = edit.create_material_expression(material, ue.MaterialExpressionTextureSample, -480, index * 220)
        sample.set_editor_property("texture", texture)
        sample.set_editor_property("sampler_type", sampler)
        assert edit.connect_material_property(sample, channel, prop), file
    assert library.save_loaded_asset(material)
    ue.log(f"DHARMA MATERIAL READY {material_path}")
