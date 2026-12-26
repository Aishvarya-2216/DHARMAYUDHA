"""Find existing Animation Blueprints and Character Blueprints in the project."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/existing_blueprints.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

def log(msg):
    with open(output_path, "a") as f:
        f.write(msg + "\n")

def find_assets_by_class(folder, class_type):
    results = []
    for asset_data in library.list_assets(folder, True):
        asset = library.load_asset(asset_data)
        if asset and isinstance(asset, class_type):
            results.append(asset)
    return results

# Search entire content for relevant blueprints
log("=== Searching for Animation Blueprints ===")
anim_bps = find_assets_by_class("/Game", ue.AnimBlueprint)
log(f"Found {len(anim_bps)} Animation Blueprints:")
for bp in sorted(anim_bps, key=lambda x: x.get_path_name()):
    log(f"  {bp.get_path_name()}")

log(f"\n=== Searching for Character Blueprints ===")
char_bps = find_assets_by_class("/Game", ue.Blueprint)
log(f"Found {len(char_bps)} Blueprints total, filtering for Character...")
character_bps = []
for bp in char_bps:
    try:
        if bp.get_parent_class() and "Character" in bp.get_parent_class().get_name():
            character_bps.append(bp)
    except:
        pass
log(f"Found {len(character_bps)} Character Blueprints:")
for bp in sorted(character_bps, key=lambda x: x.get_path_name()):
    log(f"  {bp.get_path_name()}")

log(f"\n=== Searching for MetaHuman Blueprints ===")
mh_bps = find_assets_by_class("/Game/MetaHumans", ue.Blueprint)
log(f"Found {len(mh_bps)} Blueprints under /Game/MetaHumans:")
for bp in sorted(mh_bps, key=lambda x: x.get_path_name()):
    log(f"  {bp.get_path_name()}")

log(f"\n=== Listing /Game/Fighters structure ===")
def list_folder(folder, indent=0):
    prefix = "  " * indent
    try:
        for asset_data in library.list_assets(folder, False):
            asset = library.load_asset(asset_data)
            asset_type = type(asset).__name__ if asset else "Unknown"
            log(f"{prefix}{asset_data.asset_name} ({asset_type})")
        # List subfolders
        subfolders = library.list_assets(folder, True)  # recursive
        folders = set()
        for ad in subfolders:
            path = ad.package_path
            if path.startswith(folder + "/"):
                parts = path[len(folder)+1:].split("/")
                if parts:
                    folders.add(parts[0])
        for sub in sorted(folders):
            log(f"{prefix}[Folder] {sub}")
            list_folder(folder + "/" + sub, indent + 1)
    except Exception as e:
        log(f"{prefix}Error listing {folder}: {e}")

list_folder("/Game/Fighters")

log(f"\n=== Listing /Game/MetaHumans structure ===")
list_folder("/Game/MetaHumans")

log(f"\n=== BLUEPRINT SEARCH COMPLETE ===")
