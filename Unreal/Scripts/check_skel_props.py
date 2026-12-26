"""Explore Skeleton object properties for bone access."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/skeleton_props.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

with open(output_path, "w") as f:
    f.write("=== Skeleton Properties ===\n")
    
    skel = library.load_asset("/Game/Fighters/Rama/Rama/SkeletalMeshes/FighterRoot_Skeleton")
    if skel:
        f.write(f"Type: {type(skel).__name__}\n")
        methods = [m for m in dir(skel) if not m.startswith('_')]
        f.write(f"Methods: {methods}\n")
        
        # Try to get reference skeleton via editor property
        try:
            ref_skel = skel.get_editor_property("reference_skeleton")
            f.write(f"Reference skeleton: {ref_skel}\n")
            if ref_skel:
                methods2 = [m for m in dir(ref_skel) if not m.startswith('_')]
                f.write(f"Ref skeleton methods: {methods2}\n")
        except Exception as e:
            f.write(f"get_editor_property reference_skeleton failed: {e}\n")
        
        # Try other common property names
        for prop in ["skeleton", "reference_pose", "bone_tree", "get_bone_tree"]:
            try:
                val = skel.get_editor_property(prop)
                f.write(f"Property {prop}: {val}\n")
            except Exception:
                pass

with open(output_path, "a") as f:
    f.write("\nDONE\n")
