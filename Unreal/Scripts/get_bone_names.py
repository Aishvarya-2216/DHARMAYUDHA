"""Get bone names via AnimPose.get_bone_names()."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/bone_names.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

def get_bone_names(skeleton_path, name):
    with open(output_path, "a") as f:
        f.write(f"\n=== {name}: {skeleton_path} ===\n")
        skel = library.load_asset(skeleton_path)
        if not skel:
            f.write(f"  FAILED to load\n")
            return
        
        # Get reference pose and bone names
        try:
            ref_pose = skel.get_reference_pose()
            bone_names = ref_pose.get_bone_names()
            f.write(f"  Bone count: {len(bone_names)}\n")
            for b in bone_names[:100]:
                f.write(f"  {b}\n")
            if len(bone_names) > 100:
                f.write(f"  ... and {len(bone_names) - 100} more\n")
        except Exception as e:
            f.write(f"  get_reference_pose/get_bone_names failed: {e}\n")

# Prototype skeletons
get_bone_names("/Game/Fighters/Rama/Rama/SkeletalMeshes/FighterRoot_Skeleton", "Rama Prototype")
get_bone_names("/Game/Fighters/Ravana/Ravana/SkeletalMeshes/Ravana_Skeleton_Skeleton", "Ravana Prototype")

# MetaHuman - need to get their Skeleton assets
# The SkeletalMesh has a skeleton property
def get_skeleton_from_mesh(mesh_path, name):
    with open(output_path, "a") as f:
        f.write(f"\n=== {name} Skeleton from Mesh: {mesh_path} ===\n")
        mesh = library.load_asset(mesh_path)
        if not mesh:
            f.write(f"  FAILED to load mesh\n")
            return
        
        # Try to get skeleton property
        try:
            skel = mesh.get_editor_property("skeleton")
            f.write(f"  Skeleton asset: {skel.get_path_name() if skel else 'None'}\n")
            if skel:
                ref_pose = skel.get_reference_pose()
                bone_names = ref_pose.get_bone_names()
                f.write(f"  Bone count: {len(bone_names)}\n")
                for b in bone_names[:100]:
                    f.write(f"  {b}\n")
                if len(bone_names) > 100:
                    f.write(f"  ... and {len(bone_names) - 100} more\n")
        except Exception as e:
            f.write(f"  Failed to get skeleton: {e}\n")

get_skeleton_from_mesh("/Game/MetaHumans/Gameplay/Mateo/Body/SKM_MH_Rama_BodyMesh", "Rama MetaHuman")
get_skeleton_from_mesh("/Game/MetaHumans/Dominic/Body/SKM_MH_Ravana_BodyMesh", "Ravana MetaHuman")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
