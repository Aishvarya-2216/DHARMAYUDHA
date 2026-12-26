"""Import Blender wardrobe candidates separately from live combat meshes."""
from pathlib import Path
import unreal as ue

project = Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir()))
tools = ue.AssetToolsHelpers.get_asset_tools()
library = ue.EditorAssetLibrary
root = "/Game/MetaHumans/WardrobeCandidates"
for source in sorted((project / "Build/MetaHumanWearables").glob("*.glb")):
    task = ue.AssetImportTask()
    task.filename = str(source)
    task.destination_path = root + "/" + source.stem
    task.automated = task.replace_existing = task.save = True
    tools.import_asset_tasks([task])
    outputs = task.get_objects()
    assert any(isinstance(obj, (ue.SkeletalMesh, ue.StaticMesh)) for obj in outputs), source
    for obj in outputs:
        if isinstance(obj, ue.Texture2D):
            obj.set_editor_property("max_texture_size", 2048)
            library.save_loaded_asset(obj)
    ue.log(f"DHARMA WARDROBE {source.name}: {len(outputs)} imported assets")
