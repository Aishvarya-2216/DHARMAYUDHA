"""Try op_stack approach for IK Retargeter operations."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/opstack_test.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== op_stack approach ===\n")
    
    retargeter = tools.create_asset("OpStackTest", "/Game/MetaHumans/Retargeted", ue.IKRetargeter, None)
    if retargeter:
        f.write(f"Created: {retargeter.get_path_name()}\n")
        
        # Check op_stack property
        for prop in ["op_stack", "operations", "op_stack_data"]:
            try:
                val = retargeter.get_editor_property(prop)
                f.write(f"\n{prop}: {val}\n")
                f.write(f"  Type: {type(val)}\n")
            except Exception as e:
                f.write(f"\n{prop}: FAILED ({e})\n")
        
        # Try using the profile with proper map type for chain_settings
        f.write("\n--- RetargetProfile with proper chain_settings map ---\n")
        try:
            profile = ue.RetargetProfile()
            # chain_settings is a MapProperty with TargetChainSettings values
            # Try creating a proper map
            # First, check what TargetChainSettings looks like
            f.write(f"  TargetChainSettings type check...\n")
            
            # Maybe I need to use a different approach entirely
            # Let's try setting apply_chain_settings and see if that helps
            profile.set_editor_property("apply_chain_settings", True)
            
            # Try with empty chain_settings first
            result = retargeter.set_chain_settings_in_retarget_profile(
                "mixamorig_Hips", "pelvis", profile)
            f.write(f"  Result with empty profile: {result}\n")
        except Exception as e:
            f.write(f"  FAILED: {e}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
