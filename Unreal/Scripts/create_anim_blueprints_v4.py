"""Delete broken AnimBlueprints and recreate with proper skeleton."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/create_anim_bps_v4.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
asset_tools = ue.AssetToolsHelpers.get_asset_tools()

def log(msg):
    with open(output_path, "a") as f:
        f.write(msg + "\n")

skeleton_path = "/Game/MetaHumans/Common/Female/Medium/NormalWeight/Body/metahuman_base_skel.metahuman_base_skel"
skeleton = library.load_asset(skeleton_path)
log(f"Skeleton: {skeleton.get_path_name()}")

# Delete existing broken AnimBlueprints
for path in [
    "/Game/MetaHumans/Animation/Rama/Rama_AnimBlueprint",
    "/Game/MetaHumans/Animation/Ravana/Ravana_AnimBlueprint",
]:
    if library.does_asset_exist(path):
        library.delete_asset(path)
        log(f"Deleted: {path}")

# Try creating AnimBlueprint with skeleton via factory
# In UE Python API, AnimBlueprintFactory may need skeleton set differently
# Let's try the approach of creating the asset and then finding the right way to set skeleton

def create_anim_blueprint(name, output_folder):
    anim_bp_path = f"{output_folder}/{name}_AnimBlueprint"
    log(f"\nCreating {name}_AnimBlueprint at {anim_bp_path}...")
    
    factory = ue.AnimBlueprintFactory()
    
    # Try all possible property names for skeleton
    skeleton_props = ["Skeleton", "skeleton", "TargetSkeleton", "target_skeleton", 
                      "TargetSkeletonAsset", "SkeletonAsset", "AnimSkeleton"]
    
    set_ok = False
    for prop_name in skeleton_props:
        try:
            factory.set_editor_property(prop_name, skeleton)
            log(f"  Set factory.{prop_name} = skeleton")
            set_ok = True
            break
        except Exception as e:
            pass
    
    if not set_ok:
        log(f"  WARNING: Could not set skeleton on factory - AnimBP will not compile")
    
    try:
        anim_bp = asset_tools.create_asset(f"{name}_AnimBlueprint", output_folder, ue.AnimBlueprint, factory)
        library.save_asset(anim_bp_path)
        log(f"  Created: {anim_bp.get_path_name()}")
        
        # Try to set skeleton on the anim blueprint directly
        for prop_name in ["Skeleton", "skeleton", "TargetSkeleton", "target_skeleton"]:
            try:
                anim_bp.set_editor_property(prop_name, skeleton)
                log(f"  Set anim_bp.{prop_name} = skeleton")
                library.save_asset(anim_bp_path)
                break
            except:
                pass
        
        return anim_bp
    except Exception as e:
        log(f"  ERROR: {e}")
        return None

# Create directories
for folder in ["/Game/MetaHumans/Animation/Rama", "/Game/MetaHumans/Animation/Ravana"]:
    if not library.does_directory_exist(folder):
        library.make_directory(folder)
        log(f"Created directory: {folder}")

rama_anim_bp = create_anim_blueprint("Rama", "/Game/MetaHumans/Animation/Rama")
ravana_anim_bp = create_anim_blueprint("Ravana", "/Game/MetaHumans/Animation/Ravana")

log(f"\nRama AnimBP: {rama_anim_bp.get_path_name() if rama_anim_bp else 'FAILED'}")
log(f"Ravana AnimBP: {ravana_anim_bp.get_path_name() if ravana_anim_bp else 'FAILED'}")
log(f"\n=== DONE ===")
