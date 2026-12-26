"""Create Animation Blueprints for Rama and Ravana using retargeted animations."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/create_anim_bps.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
asset_tools = ue.AssetToolsHelpers.get_asset_tools()

def log(msg):
    with open(output_path, "a") as f:
        f.write(msg + "\n")

skeleton_path = "/Game/MetaHumans/Common/Female/Medium/NormalWeight/Body/metahuman_base_skel.metahuman_base_skel"
skeleton = library.load_asset(skeleton_path)
if not skeleton:
    log(f"ERROR: Could not load skeleton {skeleton_path}")
    raise RuntimeError(f"Skeleton not found: {skeleton_path}")

log(f"Using skeleton: {skeleton.get_path_name()}")

def create_anim_blueprint(name, anim_folder, output_folder):
    """Create an Animation Blueprint for a fighter."""
    anim_bp_path = f"{output_folder}/{name}_AnimBlueprint"
    
    # Check if already exists
    if library.does_asset_exist(anim_bp_path):
        log(f"  {name}_AnimBlueprint already exists at {anim_bp_path}")
        return library.load_asset(anim_bp_path)
    
    log(f"  Creating {name}_AnimBlueprint at {anim_bp_path}...")
    
    factory = ue.AnimBlueprintFactory()
    factory.set_editor_property("Skeleton", skeleton)
    
    try:
        anim_bp = asset_tools.create_asset(f"{name}_AnimBlueprint", output_folder, ue.AnimBlueprint, factory)
        library.save_asset(anim_bp_path)
        log(f"  Created {name}_AnimBlueprint: {anim_bp.get_path_name()}")
        return anim_bp
    except Exception as e:
        log(f"  ERROR creating {name}_AnimBlueprint: {e}")
        return None

# Create Animation Blueprints
rama_anim_bp = create_anim_blueprint(
    "Rama",
    "/Game/MetaHumans/Retargeted/Rama/Retargeted",
    "/Game/MetaHumans/Animation/Rama"
)

ravana_anim_bp = create_anim_blueprint(
    "Ravana",
    "/Game/MetaHumans/Retargeted/Ravana/Retargeted",
    "/Game/MetaHumans/Animation/Ravana"
)

log(f"\n=== ANIMATION BLUEPRINT CREATION COMPLETE ===")
log(f"Rama AnimBP: {rama_anim_bp.get_path_name() if rama_anim_bp else 'FAILED'}")
log(f"Ravana AnimBP: {ravana_anim_bp.get_path_name() if ravana_anim_bp else 'FAILED'}")
