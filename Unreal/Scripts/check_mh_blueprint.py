"""Check MetaHuman Blueprint internals for existing retargeting."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/mh_blueprint_check.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

def check_blueprint(name, bp_path):
    with open(output_path, "a") as f:
        f.write(f"\n=== {name} Blueprint: {bp_path} ===\n")
        bp = library.load_asset(bp_path)
        if not bp:
            f.write(f"  FAILED to load Blueprint\n")
            return
        
        f.write(f"  Blueprint loaded: {bp.get_path_name()}\n")
        
        # Check for related assets
        # Look for Animation Blueprint or retargeting assets in same folder
        folder = "/".join(bp_path.split("/")[:4])
        f.write(f"  Folder: {folder}\n")
        
        assets = library.list_assets(folder, True, False)
        f.write(f"  Assets in folder: {len(assets)}\n")
        for a in assets[:30]:
            asset = library.load_asset(a)
            asset_type = type(asset).__name__ if asset else "Unknown"
            f.write(f"    {a} ({asset_type})\n")

check_blueprint("Rama", "/Game/MetaHumans/Gameplay/Mateo/BP_Mateo")
check_blueprint("Ravana", "/Game/MetaHumans/Dominic/BP_Dominic")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
