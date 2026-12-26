"""Create Animation Blueprints with skeleton set on factory before creation."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/create_anim_bps_v3.txt"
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

def create_anim_blueprint_with_skel(name, output_folder):
    anim_bp_path = f"{output_folder}/{name}_AnimBlueprint"
    
    if library.does_asset_exist(anim_bp_path):
        log(f"  {name}_AnimBlueprint already exists, deleting...")
        library.delete_asset(anim_bp_path)
    
    log(f"  Creating {name}_AnimBlueprint at {anim_bp_path}...")
    
    factory = ue.AnimBlueprintFactory()
    
    # Try direct attribute assignment
    try:
        factory.skeleton = skeleton
        log(f"  Set factory.skeleton directly")
    except Exception as e:
        log(f"  Direct attribute failed: {e}")
        # Try set_editor_property with different name
        for prop_name in ["Skeleton", "skeleton", "TargetSkeleton", "target_skeleton"]:
            try:
                factory.set_editor_property(prop_name, skeleton)
                log(f"  Set factory.{prop_name} via set_editor_property")
                break
            except:
                continue
    
    try:
        anim_bp = asset_tools.create_asset(f"{name}_AnimBlueprint", output_folder, ue.AnimBlueprint, factory)
        library.save_asset(anim_bp_path)
        log(f"  Created: {anim_bp.get_path_name()}")
        
        # Verify skeleton on created anim blueprint
        try:
            skel = anim_bp.get_editor_property("Skeleton")
            log(f"  AnimBlueprint skeleton: {skel.get_path_name() if skel else 'None'}")
        except Exception as e:
            log(f"  Could not read skeleton from anim bp: {e}")
        
        return anim_bp
    except Exception as e:
        log(f"  ERROR creating {name}_AnimBlueprint: {e}")
        return None

# Create directories first
for folder in ["/Game/MetaHumans/Animation/Rama", "/Game/MetaHumans/Animation/Ravana"]:
    if not library.does_directory_exist(folder):
        library.make_directory(folder)
        log(f"  Created directory: {folder}")

# Create Animation Blueprints
rama_anim_bp = create_anim_blueprint_with_skel("Rama", "/Game/MetaHumans/Animation/Rama")
ravana_anim_bp = create_anim_blueprint_with_skel("Ravana", "/Game/MetaHumans/Animation/Ravana")

log(f"\nRama AnimBP: {rama_anim_bp.get_path_name() if rama_anim_bp else 'FAILED'}")
log(f"Ravana AnimBP: {ravana_anim_bp.get_path_name() if ravana_anim_bp else 'FAILED'}")
log(f"\n=== DONE ===")
