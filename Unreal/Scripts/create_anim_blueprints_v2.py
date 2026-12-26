"""Check AnimBlueprintFactory properties and try creating AnimBlueprint."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/create_anim_bps_v2.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
asset_tools = ue.AssetToolsHelpers.get_asset_tools()

def log(msg):
    with open(output_path, "a") as f:
        f.write(msg + "\n")

# Check AnimBlueprintFactory properties
factory = ue.AnimBlueprintFactory()
log("=== AnimBlueprintFactory properties ===")
try:
    props = factory.get_class().get_properties()
    for p in props:
        log(f"  {p.get_name()} ({p.get_type() if hasattr(p, 'get_type') else 'unknown'})")
except Exception as e:
    log(f"  Error listing properties: {e}")

# Try to find skeleton property
skeleton_path = "/Game/MetaHumans/Common/Female/Medium/NormalWeight/Body/metahuman_base_skel.metahuman_base_skel"
skeleton = library.load_asset(skeleton_path)
log(f"\nSkeleton: {skeleton.get_path_name() if skeleton else 'NOT FOUND'}")

# Try creating AnimBlueprint without skeleton first
output_folder = "/Game/MetaHumans/Animation/Rama"
anim_bp_path = f"{output_folder}/Rama_AnimBlueprint"

if not library.does_asset_exist(anim_bp_path):
    log(f"\nCreating Rama_AnimBlueprint at {anim_bp_path}...")
    try:
        factory2 = ue.AnimBlueprintFactory()
        anim_bp = asset_tools.create_asset("Rama_AnimBlueprint", output_folder, ue.AnimBlueprint, factory2)
        library.save_asset(anim_bp_path)
        log(f"  Created: {anim_bp.get_path_name()}")
        
        # Try to set skeleton on the anim blueprint
        try:
            anim_bp.set_editor_property("Skeleton", skeleton)
            log(f"  Skeleton set on AnimBlueprint")
        except Exception as e:
            log(f"  Could not set skeleton: {e}")
        
        library.save_asset(anim_bp_path)
    except Exception as e:
        log(f"  ERROR: {e}")
else:
    log(f"\nRama_AnimBlueprint already exists")

log(f"\n=== DONE ===")
