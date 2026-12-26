"""Check MetaHuman leg bone names and complete Rama retarget setup."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/rama_complete.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== Check MetaHuman leg bones ===\n")
    
    # Check target MetaHuman bones
    target_mesh = library.load_asset("/Game/MetaHumans/Gameplay/Mateo/Body/SKM_MH_Rama_BodyMesh")
    target_skel = target_mesh.get_editor_property("skeleton")
    target_ref_pose = ue.AnimPoseExtensions.get_reference_pose(target_skel)
    target_bones = [str(b) for b in ue.AnimPoseExtensions.get_bone_names(target_ref_pose)]
    
    leg_bones = [b for b in target_bones if any(k in b.lower() for k in ['leg', 'foot', 'toe', 'thigh', 'calf'])]
    f.write(f"Leg-related bones in MetaHuman:\n")
    for b in leg_bones:
        f.write(f"  {b}\n")
    
    f.write(f"\nTotal bones: {len(target_bones)}\n")
    f.write(f"First 20: {target_bones[:20]}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
