"""List project folder structure correctly."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/folder_structure.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

def log(msg):
    with open(output_path, "a") as f:
        f.write(msg + "\n")

def list_folder_contents(folder, indent=0):
    prefix = "  " * indent
    try:
        assets = library.list_assets(folder, recursive=False)
        subfolders = library.list_assets(folder, recursive=True)
        
        # Get unique subfolder names
        folders = set()
        for path in subfolders:
            if path.startswith(folder + "/"):
                parts = path[len(folder)+1:].split("/")
                if len(parts) > 1:
                    folders.add(parts[0])
                elif parts[0]:
                    folders.add(parts[0])
        
        # Filter out items that are actually files (not folders)
        # Assets directly in folder are files, subfolders are in folders set
        for asset_path in sorted(assets):
            asset = library.load_asset(asset_path)
            asset_type = type(asset).__name__ if asset else "Unknown"
            log(f"{prefix}{asset_path.split('/')[-1]} ({asset_type})")
        
        for sub in sorted(folders):
            sub_full = folder + "/" + sub
            # Check if this is really a folder (has assets)
            sub_assets = library.list_assets(sub_full, recursive=False)
            if sub_assets:
                log(f"{prefix}[Folder] {sub}")
                list_folder_contents(sub_full, indent + 1)
    except Exception as e:
        log(f"{prefix}Error listing {folder}: {e}")

log("=== /Game/Fighters ===")
list_folder_contents("/Game/Fighters")

log(f"\n=== /Game/MetaHumans ===")
list_folder_contents("/Game/MetaHumans")

log(f"\n=== STRUCTURE COMPLETE ===")
