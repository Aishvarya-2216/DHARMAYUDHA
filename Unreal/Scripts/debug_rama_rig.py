"""Debug IK Rig bones after setting skeletal mesh."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/rama_rig_debug.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== Debug IK Rig bones ===\n")
    
    # Create source IK Rig
    rig = tools.create_asset("DebugRig", "/Game/MetaHumans/Retargeted", ue.IKRigDefinition, None)
    if not rig:
        f.write("Failed to create rig\n")
    else:
        f.write(f"Created rig: {rig.get_path_name()}\n")
        ctrl = ue.IKRigController.get_controller(rig)
        if ctrl:
            f.write(f"Got controller: {ctrl}\n")
            
            # Set skeletal mesh
            mesh = library.load_asset("/Game/Fighters/Rama/Rama/SkeletalMeshes/Rama")
            if mesh:
                f.write(f"Loaded mesh: {mesh.get_path_name()}\n")
                result = ctrl.set_skeletal_mesh(mesh)
                f.write(f"set_skeletal_mesh result: {result}\n")
                
                # Check what skeleton we have
                try:
                    skel = ctrl.get_skeletal_mesh()
                    f.write(f"get_skeletal_mesh: {skel}\n")
                    if skel:
                        f.write(f"  Skeleton: {skel.get_path_name() if hasattr(skel, 'get_path_name') else 'N/A'}\n")
                except Exception as e:
                    f.write(f"get_skeletal_mesh FAILED: {e}\n")
                
                # Try to get bone names via AnimPoseExtensions
                try:
                    ref_pose = unreal.AnimPoseExtensions.get_reference_pose(skel.skeleton)
                    bone_names = unreal.AnimPoseExtensions.get_bone_names(ref_pose)
                    f.write(f"\nBone count: {len(bone_names)}\n")
                    # Check for mixamorig bones
                    has_hips = any("mixamorig_Hips" in b for b in bone_names)
                    f.write(f"Has mixamorig_Hips: {has_hips}\n")
                    # Find pelvis-like bones
                    pelvis_bones = [b for b in bone_names if 'pelvis' in b.lower() or 'hips' in b.lower() or 'Hips' in b]
                    f.write(f"Pelvis-like bones: {pelvis_bones[:10]}\n")
                    # Print first 30 bones
                    f.write(f"First 30 bones:\n")
                    for b in bone_names[:30]:
                        f.write(f"  {b}\n")
                except Exception as e:
                    f.write(f"Bone access FAILED: {e}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
