"""Debug IK Rig bones with proper unreal reference."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/rama_rig_debug2.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== Debug IK Rig bones v2 ===\n")
    
    rig = tools.create_asset("DebugRig2", "/Game/MetaHumans/Retargeted", ue.IKRigDefinition, None)
    if not rig:
        f.write("Failed to create rig\n")
    else:
        f.write(f"Created rig: {rig.get_path_name()}\n")
        ctrl = ue.IKRigController.get_controller(rig)
        if ctrl:
            mesh = library.load_asset("/Game/Fighters/Rama/Rama/SkeletalMeshes/Rama")
            if mesh:
                result = ctrl.set_skeletal_mesh(mesh)
                f.write(f"set_skeletal_mesh: {result}\n")
                
                skel = ctrl.get_skeletal_mesh()
                f.write(f"get_skeletal_mesh: {skel}\n")
                
                # Get bone names via AnimPoseExtensions
                try:
                    skel_asset = skel
                    skeleton = skel_asset.get_editor_property("skeleton")
                    f.write(f"Skeleton asset: {skeleton}\n")
                    
                    if skeleton:
                        ref_pose = ue.AnimPoseExtensions.get_reference_pose(skeleton)
                        bone_names = ue.AnimPoseExtensions.get_bone_names(ref_pose)
                        f.write(f"\nBone count: {len(bone_names)}\n")
                        
                        has_hips = any("mixamorig_Hips" in b for b in bone_names)
                        f.write(f"Has mixamorig_Hips: {has_hips}\n")
                        
                        pelvis_bones = [b for b in bone_names if 'pelvis' in b.lower() or 'hips' in b.lower()]
                        f.write(f"Pelvis-like bones: {pelvis_bones[:10]}\n")
                        
                        f.write(f"\nFirst 40 bones:\n")
                        for b in bone_names[:40]:
                            f.write(f"  {b}\n")
                except Exception as e:
                    f.write(f"\nBone access FAILED: {e}\n")
                    import traceback
                    f.write(f"Traceback: {traceback.format_exc()}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
