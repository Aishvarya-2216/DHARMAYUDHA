"""Search for IK Retargeters in plugin content."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/retargeter_search.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

with open(output_path, "w") as f:
    f.write("=== Searching for IK Retargeters ===\n")
    
    # Check plugin content directories
    plugin_paths = [
        "/Game/MetaHumans",
        "/Game/Animation",
        "/Game/Retargeting",
        "/Game/Mannequin",
        "/Game/Characters",
    ]
    
    for path in plugin_paths:
        assets = library.list_assets(path, True, False)
        f.write(f"\n{path}: {len(assets)} assets\n")
        for a in assets[:50]:
            asset = library.load_asset(a)
            if isinstance(asset, ue.IKRetargeter):
                f.write(f"  IK RETARGETER: {a}\n")
            elif isinstance(asset, ue.IKRigDefinition):
                f.write(f"  IK RIG: {a}\n")
    
    # Check engine plugin content via Asset Registry
    f.write("\n=== Asset Registry search ===\n")
    try:
        asset_registry = ue.AssetRegistryHelpers.get_asset_registry()
        # Search for IK Retargeter assets
        filters = ue.ARFilter(
            package_paths=["/Game/MetaHumans", "/Game/Animation", "/Game/Retargeting"],
            class_paths=["/Script/IKRigEditor.IKRetargeter"],
        )
        found = asset_registry.get_assets(filters)
        f.write(f"Found via Asset Registry: {len(found)}\n")
        for a in found[:20]:
            f.write(f"  {a.package_name}\n")
    except Exception as e:
        f.write(f"Asset Registry search failed: {e}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
