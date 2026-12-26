"""Check BP_Mateo and BP_Dominic skeletons and animation blueprints."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/bp_skeleton_check.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

def log(msg):
    with open(output_path, "a") as f:
        f.write(msg + "\n")

for bp_path in ["/Game/MetaHumans/Gameplay/Mateo/BP_Mateo", "/Game/MetaHumans/Dominic/BP_Dominic"]:
    bp = library.load_asset(bp_path)
    if not bp:
        log(f"Could not load {bp_path}")
        continue
    
    log(f"\n=== {bp_path} ===")
    log(f"  Class: {bp.get_class().get_name()}")
    
    # Try to get the skeleton mesh component
    try:
        # Get the default object
        default_obj = bp.get_default_object()
        log(f"  Default object: {default_obj}")
        
        # Try to find skeletal mesh component
        for comp_name in default_obj.get_class().get_default_object().__dict__ if hasattr(default_obj, '__dict__') else []:
            pass
    except Exception as e:
        log(f"  Error getting default object: {e}")
    
    # Try to get the skeleton from the blueprint's generated class
    try:
        generated_class = bp.get_generated_class()
        log(f"  Generated class: {generated_class.get_name() if generated_class else 'None'}")
    except Exception as e:
        log(f"  Error getting generated class: {e}")
    
    # Try to find Animation Blueprint reference
    try:
        # Look for AnimBlueprintGeneratedClass or similar
        log(f"  Blueprint properties: {[p.get_name() for p in bp.get_class().get_properties()]}")
    except Exception as e:
        log(f"  Error listing properties: {e}")

# Check what skeleton MH_Rama and MH_Ravana use
for mh_path in ["/Game/MetaHumans/Authoring/MH_Rama", "/Game/MetaHumans/Authoring/MH_Ravana"]:
    mh = library.load_asset(mh_path)
    if not mh:
        log(f"\nCould not load {mh_path}")
        continue
    
    log(f"\n=== {mh_path} ===")
    log(f"  Class: {mh.get_class().get_name()}")
    
    try:
        skel = mh.get_skeleton()
        log(f"  Skeleton: {skel.get_path_name() if skel else 'None'}")
    except Exception as e:
        log(f"  Skeleton error: {e}")

log(f"\n=== CHECK COMPLETE ===")
