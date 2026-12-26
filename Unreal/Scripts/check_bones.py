"""Check bone compatibility between prototype and MetaHuman skeletons."""
import unreal as ue
import os

library = ue.EditorAssetLibrary
output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/bone_check_output.txt"
if os.path.exists(output_path):
    os.remove(output_path)

def safe_get(obj, attr, default="N/A"):
    try:
        return getattr(obj, attr)
    except Exception:
        try:
            return obj.get_method(attr) if hasattr(obj, 'get_method') else default
        except Exception:
            return default

def check_compatibility(name, bp_path, anim_folder, target_mesh_path):
    with open(output_path, "a") as f:
        f.write(f"\n=== {name} ===\n")
        
        target_mesh = library.load_asset(target_mesh_path)
        if not target_mesh:
            f.write(f"FAILED to load target mesh {target_mesh_path}\n")
            return
        
        f.write(f"Target mesh: {target_mesh_path}\n")
        
        proto_mesh_path = f"/Game/Fighters/{name}/{name}/SkeletalMeshes/{name}"
        proto_mesh = library.load_asset(proto_mesh_path)
        if not proto_mesh:
            f.write(f"FAILED to load prototype mesh {proto_mesh_path}\n")
            return
        
        f.write(f"Prototype mesh: {proto_mesh_path}\n")
        
        for anim_name in ["Fighting_Idle", "Lead_Jab"]:
            for asset_data in library.list_assets(anim_folder, True):
                asset = library.load_asset(asset_data)
                if isinstance(asset, ue.AnimSequence) and anim_name in asset.get_name():
                    f.write(f"  Animation: {asset.get_name()}\n")
                    try:
                        length = asset.get_play_length()
                        f.write(f"    Length: {length:.3f}s\n")
                    except Exception:
                        f.write(f"    Length: N/A\n")
                    try:
                        fps = asset.get_frame_rate()
                        f.write(f"    FPS: {fps}\n")
                    except Exception:
                        f.write(f"    FPS: N/A\n")
                    try:
                        skel = asset.get_skeleton()
                        f.write(f"    Skeleton: {skel.get_path_name() if skel else 'None'}\n")
                    except Exception as e:
                        f.write(f"    Skeleton error: {e}\n")

check_compatibility("Rama", "/Game/MetaHumans/Gameplay/Mateo/BP_Mateo",
                   "/Game/Fighters/Rama/Rama/SkeletalMeshes",
                   "/Game/MetaHumans/Gameplay/Mateo/Body/SKM_MH_Rama_BodyMesh")

check_compatibility("Ravana", "/Game/MetaHumans/Dominic/BP_Dominic",
                   "/Game/Fighters/Ravana/Ravana/SkeletalMeshes",
                   "/Game/MetaHumans/Dominic/Body/SKM_MH_Ravana_BodyMesh")

with open(output_path, "a") as f:
    f.write("\nCOMPLETED\n")
