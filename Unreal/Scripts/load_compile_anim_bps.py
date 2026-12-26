"""Load Animation Blueprints to trigger compilation."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/load_compile_anim_bps.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

def log(msg):
    with open(output_path, "a") as f:
        f.write(msg + "\n")

for bp_path in [
    "/Game/MetaHumans/Animation/Rama/Rama_AnimBlueprint",
    "/Game/MetaHumans/Animation/Ravana/Ravana_AnimBlueprint",
]:
    log(f"\n=== Loading {bp_path} ===")
    
    # Load the asset (this may trigger compilation)
    anim_bp = library.load_asset(bp_path)
    if anim_bp:
        log(f"  Loaded: {anim_bp.get_path_name()}")
        log(f"  Class: {anim_bp.get_class().get_name()}")
        
        # Try to get the skeleton
        try:
            skel = anim_bp.get_editor_property("TargetSkeleton")
            log(f"  TargetSkeleton: {skel.get_path_name() if skel else 'None'}")
        except Exception as e:
            log(f"  Could not read TargetSkeleton: {e}")
        
        # Save to trigger compilation
        library.save_asset(bp_path)
        log(f"  Saved")
    else:
        log(f"  Failed to load")

log(f"\n=== LOAD COMPLETE ===")
