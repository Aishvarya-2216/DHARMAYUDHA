import unreal
from pathlib import Path

library = unreal.EditorAssetLibrary
mesh = library.load_asset("/Game/Fighters/Ravana/Ravana/SkeletalMeshes/Ravana")
assert mesh, "Ravana mesh not found"
out = Path(unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_dir())) / "Unreal/Build/LiveRavana_export.glb"
task = unreal.AssetExportTask()
task.object = mesh
task.filename = str(out)
task.export_format = None
task.options = None
task.autoSave = False
task.replace_existing = True
ok = unreal.Exporter.run_asset_export_task(task)
print("EXPORT OK:", ok, "OUT:", out, "exists:", out.exists())
