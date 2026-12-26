"""Check IK Rig bone names with Name object handling."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/rama_rig_debug3.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== Debug IK Rig bones v3 ===\n")
    
    rig = tools.create_asset("DebugRig3", "/Game/MetaHumans/Retargeted", ue.IKRigDefinition, None)
    if not rig:
        f.write("Failed to create rig\n")
    else:
        f.write(f"Created rig: {rig.get_path_name()}\n")
        ctrl = ue.IKRigController.get_controller(rig)
        if ctrl:
            mesh = library.load_asset("/Game/Fighters/Rama/Rama/SkeletalMeshes/Rama")
            if mesh:
                ctrl.set_skeletal_mesh(mesh)
                skel = ctrl.get_skeletal_mesh()
                skeleton = skel.get_editor_property("skeleton")
                ref_pose = ue.AnimPoseExtensions.get_reference_pose(skeleton)
                bone_names = ue.AnimPoseExtensions.get_bone_names(ref_pose)
                f.write(f"Bone count: {len(bone_names)}\n")
                
                # Convert Name objects to strings
                str_names = [str(b) for b in bone_names]
                has_hips = any("mixamorig_Hips" in b for b in str_names)
                f.write(f"Has mixamorig_Hips: {has_hips}\n")
                
                pelvis_bones = [b for b in str_names if 'pelvis' in b.lower() or 'hips' in b.lower()]
                f.write(f"Pelvis-like bones: {pelvis_bones[:10]}\n")
                
                f.write(f"\nFirst 40 bones:\n")
                for b in str_names[:40]:
                    f.write(f"  {b}\n")
                
                # Check if this is the source or target skeleton
                f.write(f"\n--- Target skeleton check ---\n")
                target_mesh = library.load_asset("/Game/MetaHumans/Gameplay/Mateo/Body/SKM_MH_Rama_BodyMesh")
                target_skel = target_mesh.get_editor_property("skeleton")
                target_ref_pose = ue.AnimPoseExtensions.get_reference_pose(target_skel)
                target_bones = [str(b) for b in ue.AnimPoseExtensions.get_bone_names(target_ref_pose)]
                f.write(f"Target bone count: {len(target_bones)}\n")
                f.write(f"Target has 'pelvis': {any('pelvis' in b.lower() for b in target_bones)}\n")
                f.write(f"Target first 10 bones: {target_bones[:10]}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
