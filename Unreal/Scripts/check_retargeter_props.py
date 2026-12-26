"""Check IK Retargeter and IK Rig properties for configuration."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/retargeter_props.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

with open(output_path, "w") as f:
    f.write("=== IK Retargeter Properties ===\n")
    retargeter = library.load_asset("/Game/MetaHumans/Retargeted/TestRetargeter")
    if retargeter:
        props = [m for m in dir(retargeter) if not m.startswith('_') and not callable(getattr(retargeter, m, None))]
        f.write(f"Non-callable properties: {props}\n")
        
        # Try common property names
        for prop in ["source_ik_rig", "target_ik_rig", "source", "target", "retarget_profile", "profile"]:
            try:
                val = retargeter.get_editor_property(prop)
                f.write(f"  {prop}: {val}\n")
            except Exception:
                pass
    
    f.write(f"\n=== IK Rig Definition Properties ===\n")
    rig = library.load_asset("/Game/MetaHumans/Retargeted/TestRig3")
    if rig:
        # Check for SolverStack
        for prop in ["solver_stack", "SolverStack", "solver_stack_asset", "skeleton"]:
            try:
                val = rig.get_editor_property(prop)
                f.write(f"  {prop}: {val}\n")
            except Exception:
                pass
        
        # Check all editor properties
        try:
            all_props = rig.get_editor_property("__property_names__") if hasattr(rig, 'get_editor_property') else None
            f.write(f"  All props (trying): {all_props}\n")
        except Exception:
            pass

with open(output_path, "a") as f:
    f.write("\nDONE\n")
