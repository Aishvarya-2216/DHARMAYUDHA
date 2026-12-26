"""Create and configure IK Rigs and IK Retargeter in one session."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/full_setup.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== Full IK Retargeting Setup ===\n")
    
    folder = "/Game/MetaHumans/Retargeted"
    library.make_directory(folder)
    
    # 1. Create source IK Rig for Rama prototype
    f.write("\n--- Creating Source IK Rig (Rama Prototype) ---\n")
    try:
        source_rig = tools.create_asset("Rama_SourceIKRig", folder, ue.IKRigDefinition, None)
        f.write(f"Created: {source_rig}\n")
        if source_rig:
            f.write(f"  Path: {source_rig.get_path_name()}\n")
            # Try to set skeleton
            try:
                source_rig.set_editor_property("skeleton", 
                    library.load_asset("/Game/Fighters/Rama/Rama/SkeletalMeshes/FighterRoot_Skeleton"))
                f.write(f"  Skeleton set\n")
            except Exception as e:
                f.write(f"  Could not set skeleton: {e}\n")
    except Exception as e:
        f.write(f"Failed: {e}\n")
    
    # 2. Create target IK Rig for Rama MetaHuman
    f.write("\n--- Creating Target IK Rig (Rama MetaHuman) ---\n")
    try:
        target_rig = tools.create_asset("Rama_TargetIKRig", folder, ue.IKRigDefinition, None)
        f.write(f"Created: {target_rig}\n")
        if target_rig:
            f.write(f"  Path: {target_rig.get_path_name()}\n")
            try:
                target_rig.set_editor_property("skeleton",
                    library.load_asset("/Game/MetaHumans/Gameplay/Mateo/Body/SKM_MH_Rama_BodyMesh"))
                f.write(f"  Skeleton set\n")
            except Exception as e:
                f.write(f"  Could not set skeleton: {e}\n")
    except Exception as e:
        f.write(f"Failed: {e}\n")
    
    # 3. Create IK Retargeter
    f.write("\n--- Creating IK Retargeter ---\n")
    try:
        retargeter = tools.create_asset("Rama_Retargeter", folder, ue.IKRetargeter, None)
        f.write(f"Created: {retargeter}\n")
        if retargeter:
            f.write(f"  Path: {retargeter.get_path_name()}\n")
            # Try to set source/target IK Rigs
            for prop in ["source_ik_rig", "target_ik_rig"]:
                try:
                    if "source" in prop:
                        retargeter.set_editor_property(prop, source_rig)
                    else:
                        retargeter.set_editor_property(prop, target_rig)
                    f.write(f"  {prop} set\n")
                except Exception as e:
                    f.write(f"  Could not set {prop}: {e}\n")
    except Exception as e:
        f.write(f"Failed: {e}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
