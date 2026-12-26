"""Test controller access via unreal.IKRigController / unreal.IKRetargeterController."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/controller_access2.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== Controller access via unreal.IKRigController ===\n")
    
    # Check controller classes
    rig_ctrl_cls = getattr(ue, "IKRigController", None)
    retarget_ctrl_cls = getattr(ue, "IKRetargeterController", None)
    
    f.write(f"ue.IKRigController: {rig_ctrl_cls}\n")
    f.write(f"ue.IKRetargeterController: {retarget_ctrl_cls}\n")
    
    if rig_ctrl_cls:
        methods = [m for m in dir(rig_ctrl_cls) if not m.startswith('_')]
        f.write(f"\nIKRigController class methods: {methods}\n")
        for meth in ["GetController", "SetSkeletalMesh", "AddRetargetChain", "SetPelvisBone", "SetRootMotionBone", "AddNewGoal", "AddSolver"]:
            if hasattr(rig_ctrl_cls, meth):
                f.write(f"  FOUND: {meth}\n")
            else:
                f.write(f"  MISSING: {meth}\n")
    
    if retarget_ctrl_cls:
        methods = [m for m in dir(retarget_ctrl_cls) if not m.startswith('_')]
        f.write(f"\nIKRetargeterController class methods: {methods}\n")
        for meth in ["GetController", "SetIKRig", "AddDefaultOps", "SetSourceChain", "ValidateRetargeter", "AssignIKRigToAllOps"]:
            if hasattr(retarget_ctrl_cls, meth):
                f.write(f"  FOUND: {meth}\n")
            else:
                f.write(f"  MISSING: {meth}\n")
    
    # Test creating a rig and getting its controller
    f.write("\n--- Creating test IK Rig and getting controller ---\n")
    rig = tools.create_asset("CtrlTestRig2", "/Game/MetaHumans/Retargeted", ue.IKRigDefinition, None)
    if rig:
        f.write(f"Created: {rig.get_path_name()}\n")
        if rig_ctrl_cls:
            try:
                ctrl = rig_ctrl_cls.get_controller(rig)
                f.write(f"Controller: {ctrl}\n")
                if ctrl:
                    f.write(f"Controller type: {type(ctrl)}\n")
                    ctrl_methods = [m for m in dir(ctrl) if not m.startswith('_')]
                    f.write(f"Controller methods: {ctrl_methods[:40]}...\n")
            except Exception as e:
                f.write(f"get_controller FAILED: {e}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
