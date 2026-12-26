"""Get bone names from Skeleton bone_tree property."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/bones_detail.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

def get_bones(skeleton_path, name):
    with open(output_path, "a") as f:
        f.write(f"\n=== {name}: {skeleton_path} ===\n")
        skel = library.load_asset(skeleton_path)
        if not skel:
            f.write(f"  FAILED to load\n")
            return
        
        # Get bone tree
        try:
            bone_tree = skel.get_editor_property("bone_tree")
            f.write(f"  Bone tree entries: {len(bone_tree) if bone_tree else 0}\n")
            if bone_tree:
                # First entry should contain bone name
                first = bone_tree[0]
                f.write(f"  First bone entry type: {type(first)}\n")
                if isinstance(first, dict):
                    f.write(f"  First bone keys: {list(first.keys())}\n")
                    # Look for name/bone_name/Name
                    for key in ['Name', 'name', 'BoneName', 'bone_name', 'Bone', 'bone']:
                        if key in first:
                            f.write(f"  Bone name via {key}: {first[key]}\n")
                            break
                else:
                    f.write(f"  First bone: {first}\n")
        except Exception as e:
            f.write(f"  bone_tree failed: {e}\n")
        
        # Try get_reference_pose
        try:
            ref_pose = skel.get_reference_pose()
            f.write(f"  Reference pose type: {type(ref_pose)}\n")
            methods = [m for m in dir(ref_pose) if not m.startswith('_')]
            f.write(f"  Reference pose methods: {methods[:20]}...\n")
        except Exception as e:
            f.write(f"  get_reference_pose failed: {e}\n")

get_bones("/Game/Fighters/Rama/Rama/SkeletalMeshes/FighterRoot_Skeleton", "Rama Prototype")
get_bones("/Game/MetaHumans/Gameplay/Mateo/Body/SKM_MH_Rama_BodyMesh", "Rama MetaHuman Target")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
