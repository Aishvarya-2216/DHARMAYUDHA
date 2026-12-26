"""Create Character Blueprints for Rama and Ravana."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/create_char_bps.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
asset_tools = ue.AssetToolsHelpers.get_asset_tools()

def log(msg):
    with open(output_path, "a") as f:
        f.write(msg + "\n")

# Paths
rama_skeletal_mesh = "/Game/MetaHumans/Authoring/MH_Rama"
ravana_skeletal_mesh = "/Game/MetaHumans/Authoring/MH_Ravana"
rama_anim_bp = "/Game/MetaHumans/Animation/Rama/Rama_AnimBlueprint"
ravana_anim_bp = "/Game/MetaHumans/Animation/Ravana/Ravana_AnimBlueprint"
output_folder = "/Game/MetaHumans/Characters"

# Create output directory
if not library.does_directory_exist(output_folder):
    library.make_directory(output_folder)
    log(f"Created directory: {output_folder}")

# Load assets to verify they exist
rama_mesh = library.load_asset(rama_skeletal_mesh)
ravana_mesh = library.load_asset(ravana_skeletal_mesh)
rama_abp = library.load_asset(rama_anim_bp)
ravana_abp = library.load_asset(ravana_anim_bp)

log(f"Rama mesh: {rama_mesh.get_path_name() if rama_mesh else 'NOT FOUND'}")
log(f"Ravana mesh: {ravana_mesh.get_path_name() if ravana_mesh else 'NOT FOUND'}")
log(f"Rama AnimBP: {rama_abp.get_path_name() if rama_abp else 'NOT FOUND'}")
log(f"Ravana AnimBP: {ravana_abp.get_path_name() if ravana_abp else 'NOT FOUND'}")

# Try to create Character Blueprints using BlueprintFactory
# Character Blueprint needs Character class as parent
try:
    character_class = ue.load_class("/Script/Engine.Character")
    log(f"\nCharacter class: {character_class.get_name() if character_class else 'NOT FOUND'}")
except Exception as e:
    log(f"Error loading Character class: {e}")
    character_class = None

if character_class:
    # Try creating Rama Character Blueprint
    rama_bp_path = f"{output_folder}/BP_Rama"
    if not library.does_asset_exist(rama_bp_path):
        log(f"\nCreating BP_Rama at {rama_bp_path}...")
        try:
            factory = ue.BlueprintFactory()
            factory.set_editor_property("ParentClass", character_class)
            rama_bp = asset_tools.create_asset("BP_Rama", output_folder, ue.Blueprint, factory)
            library.save_asset(rama_bp_path)
            log(f"  Created BP_Rama: {rama_bp.get_path_name()}")
        except Exception as e:
            log(f"  ERROR creating BP_Rama: {e}")
    else:
        log(f"\nBP_Rama already exists at {rama_bp_path}")

    # Try creating Ravana Character Blueprint
    ravana_bp_path = f"{output_folder}/BP_Ravana"
    if not library.does_asset_exist(ravana_bp_path):
        log(f"\nCreating BP_Ravana at {ravana_bp_path}...")
        try:
            factory = ue.BlueprintFactory()
            factory.set_editor_property("ParentClass", character_class)
            ravana_bp = asset_tools.create_asset("BP_Ravana", output_folder, ue.Blueprint, factory)
            library.save_asset(ravana_bp_path)
            log(f"  Created BP_Ravana: {ravana_bp.get_path_name()}")
        except Exception as e:
            log(f"  ERROR creating BP_Ravana: {e}")
    else:
        log(f"\nBP_Ravana already exists at {ravana_bp_path}")

log(f"\n=== CHARACTER BLUEPRINT CREATION COMPLETE ===")
