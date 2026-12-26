"""Create Character Blueprints for Rama and Ravana with Character class parent."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/create_char_bps_v3.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
asset_tools = ue.AssetToolsHelpers.get_asset_tools()

def log(msg):
    with open(output_path, "a") as f:
        f.write(msg + "\n")

# Paths
output_folder = "/Game/MetaHumans/Characters"

# Load Character class
character_class = ue.load_class(None, "/Script/Engine.Character")
log(f"Character class: {character_class.get_name()}")

# Create output directory
if not library.does_directory_exist(output_folder):
    library.make_directory(output_folder)
    log(f"Created directory: {output_folder}")

# Create Rama Character Blueprint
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

# Create Ravana Character Blueprint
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
