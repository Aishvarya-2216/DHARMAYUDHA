"""Test controller access via different patterns."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/controller_access_test.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== Controller access patterns ===\n")
    
    # Create a test IK Rig
    rig = tools.create_asset("ControllerTestRig", "/Game/MetaHumans/Retargeted", ue.IKRigDefinition, None)
    if not rig:
        f.write("Failed to create test IK Rig\n")
    else:
        f.write(f"Created IK Rig: {rig.get_path_name()}\n")
        
        # Try GetController as method on the asset
        f.write("\n--- Try rig.GetController() ---\n")
        try:
            ctrl = rig.GetController()
            f.write(f"  Got controller: {ctrl}\n")
            if ctrl:
                f.write(f"  Type: {type(ctrl)}\n")
                methods = [m for m in dir(ctrl) if not m.startswith('_')]
                f.write(f"  Methods: {methods[:30]}...\n")
        except Exception as e:
            f.write(f"  FAILED: {e}\n")
        
        # Try call_method GetController
        f.write("\n--- Try call_method GetController ---\n")
        try:
            ctrl = rig.call_method("GetController", ())
            f.write(f"  Got controller: {ctrl}\n")
        except Exception as e:
            f.write(f"  FAILED: {e}\n")
        
        # Check if there are any controller-related methods on the rig
        f.write("\n--- Rig methods with 'controller' ---\n")
        rig_methods = [m for m in dir(rig) if 'controller' in m.lower()]
        f.write(f"  {rig_methods}\n")
        
        # Try accessing controller property
        f.write("\n--- Try rig.get_editor_property('Controller') ---\n")
        try:
            ctrl = rig.get_editor_property("Controller")
            f.write(f"  Got: {ctrl}\n")
            if ctrl:
                f.write(f"  Type: {type(ctrl)}\n")
        except Exception as e:
            f.write(f"  FAILED: {e}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
