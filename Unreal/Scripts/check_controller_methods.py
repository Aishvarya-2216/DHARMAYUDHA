"""Check full controller instance methods for key operations."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/controller_methods.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== IK Rig Controller instance methods ===\n")
    rig = tools.create_asset("MethodsTestRig", "/Game/MetaHumans/Retargeted", ue.IKRigDefinition, None)
    if rig:
        ctrl = ue.IKRigController.get_controller(rig)
        if ctrl:
            methods = [m for m in dir(ctrl) if not m.startswith('_')]
            f.write(f"Total methods: {len(methods)}\n")
            # Check key methods
            key_methods = [
                "set_skeletal_mesh", "get_skeletal_mesh", "add_retarget_chain",
                "set_pelvis_bone", "set_root_motion_bone", "add_new_goal",
                "add_solver", "get_retarget_chains", "get_root_motion_bone",
                "get_pelvis_bone", "get_retarget_root", "apply_auto_generated_retarget_definition",
                "apply_retarget_definition", "mirror_retarget_chain"
            ]
            for m in key_methods:
                if m in methods:
                    f.write(f"  FOUND: {m}\n")
                else:
                    f.write(f"  MISSING: {m}\n")
    
    f.write("\n=== IK Retargeter Controller instance methods ===\n")
    retargeter = tools.create_asset("MethodsTestRTG", "/Game/MetaHumans/Retargeted", ue.IKRetargeter, None)
    if retargeter:
        ctrl = ue.IKRetargeterController.get_controller(retargeter)
        if ctrl:
            methods = [m for m in dir(ctrl) if not m.startswith('_')]
            f.write(f"Total methods: {len(methods)}\n")
            key_methods = [
                "set_ik_rig", "get_ik_rig", "add_default_ops", "assign_ik_rig_to_all_ops",
                "set_source_chain", "validate_retargeter", "auto_map_chains",
                "auto_align_bones", "get_num_retarget_ops", "add_retarget_op",
                "get_retarget_op_types", "get_source_chain", "get_target_ik_rig_for_op",
                "get_all_chain_settings", "get_chain_map", "get_retarget_poses",
                "create_retarget_pose", "export_retarget_pose_to_pose_asset"
            ]
            for m in key_methods:
                if m in methods:
                    f.write(f"  FOUND: {m}\n")
                else:
                    f.write(f"  MISSING: {m}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
