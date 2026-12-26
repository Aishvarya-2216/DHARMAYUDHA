"""Check skeleton bone structures for retarget chain setup."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/bones_info.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

def get_skeleton_bones(skeleton_path, name):
    with open(output_path, "a") as f:
        f.write(f"\n=== {name} Skeleton: {skeleton_path} ===\n")
        skel = library.load_asset(skeleton_path)
        if not skel:
            f.write(f"  FAILED to load skeleton\n")
            return
        
        # Try to get bone names
        try:
            bones = skel.get_bone_names()
            f.write(f"  Bone count: {len(bones)}\n")
            for b in bones[:50]:
                f.write(f"  {b}\n")
            if len(bones) > 50:
                f.write(f"  ... and {len(bones) - 50} more\n")
        except Exception as e:
            f.write(f"  get_bone_names failed: {e}\n")
            # Try alternative
            try:
                ref_skel = skel.get_reference_skeleton()
                if ref_skel:
                    bones = ref_skel.get_bone_names()
                    f.write(f"  Ref skeleton bone count: {len(bones)}\n")
                    for b in bones[:50]:
                        f.write(f"  {b}\n")
            except Exception as e2:
                f.write(f"  get_reference_skeleton failed: {e2}\n")

get_skeleton_bones("/Game/Fighters/Rama/Rama/SkeletalMeshes/FighterRoot_Skeleton", "Rama Prototype")
get_skeleton_bones("/Game/MetaHumans/Gameplay/Mateo/Body/SKM_MH_Rama_BodyMesh", "Rama MetaHuman Target")

get_skeleton_bones("/Game/Fighters/Ravana/Ravana/SkeletalMeshes/Ravana_Skeleton_Skeleton", "Ravana Prototype")
get_skeleton_bones("/Game/MetaHumans/Dominic/Body/SKM_MH_Ravana_BodyMesh", "Ravana MetaHuman Target")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
