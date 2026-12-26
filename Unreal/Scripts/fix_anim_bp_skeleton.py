"""Try to set skeleton on existing AnimBlueprints."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/fix_anim_bp_skeleton.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

def log(msg):
    with open(output_path, "a") as f:
        f.write(msg + "\n")

skeleton_path = "/Game/MetaHumans/Common/Female/Medium/NormalWeight/Body/metahuman_base_skel.metahuman_base_skel"
skeleton = library.load_asset(skeleton_path)
log(f"Skeleton: {skeleton.get_path_name()}")

for bp_path in [
    "/Game/MetaHumans/Animation/Rama/Rama_AnimBlueprint",
    "/Game/MetaHumans/Animation/Ravana/Ravana_AnimBlueprint",
]:
    anim_bp = library.load_asset(bp_path)
    if not anim_bp:
        log(f"\nCould not load {bp_path}")
        continue
    
    log(f"\n=== {bp_path} ===")
    log(f"  Class: {anim_bp.get_class().get_name()}")
    
    set_ok = False
    for prop_name in ["Skeleton", "skeleton", "TargetSkeleton", "target_skeleton",
                      "SkeletonAsset", "skeleton_asset", "AnimSkeleton"]:
        try:
            anim_bp.set_editor_property(prop_name, skeleton)
            log(f"  Set {prop_name} = skeleton SUCCESS")
            set_ok = True
            break
        except Exception:
            pass
    
    if not set_ok:
        try:
            anim_bp.skeleton = skeleton
            log(f"  Set .skeleton = skeleton SUCCESS (direct attr)")
            set_ok = True
        except Exception:
            log(f"  Could not set skeleton via any property")
    
    if set_ok:
        library.save_asset(bp_path)
        log(f"  Saved {bp_path}")
    
    # Try reading current skeleton
    try:
        current = anim_bp.get_editor_property("Skeleton")
        log(f"  Current Skeleton: {current.get_path_name() if current else 'None'}")
    except Exception:
        try:
            current = anim_bp.get_editor_property("TargetSkeleton")
            log(f"  Current TargetSkeleton: {current.get_path_name() if current else 'None'}")
        except Exception:
            log(f"  Could not read skeleton property")

log(f"\n=== DONE ===")
