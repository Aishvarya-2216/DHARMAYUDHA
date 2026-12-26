"""Test controller API access in Python."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/controller_api_test.txt"
if os.path.exists(output_path):
    os.remove(output_path)

with open(output_path, "w") as f:
    f.write("=== Controller API test ===\n")
    
    # Check for controller classes
    rig_ctrl = getattr(ue, "UIKRigController", None)
    retarget_ctrl = getattr(ue, "UIKRetargeterController", None)
    
    f.write(f"UIKRigController: {rig_ctrl}\n")
    f.write(f"UIKRetargeterController: {retarget_ctrl}\n")
    
    if rig_ctrl:
        methods = [m for m in dir(rig_ctrl) if not m.startswith('_')]
        f.write(f"\nUIKRigController methods: {methods}\n")
        
        # Check key methods
        for meth in ["GetController", "SetSkeletalMesh", "AddRetargetChain", "SetPelvisBone", "SetRootMotionBone"]:
            if hasattr(rig_ctrl, meth):
                f.write(f"  FOUND: {meth}\n")
            else:
                f.write(f"  MISSING: {meth}\n")
    
    if retarget_ctrl:
        methods = [m for m in dir(retarget_ctrl) if not m.startswith('_')]
        f.write(f"\nUIKRetargeterController methods: {methods}\n")
        
        for meth in ["GetController", "SetIKRig", "AddDefaultOps", "SetSourceChain", "ValidateRetargeter"]:
            if hasattr(retarget_ctrl, meth):
                f.write(f"  FOUND: {meth}\n")
            else:
                f.write(f"  MISSING: {meth}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
