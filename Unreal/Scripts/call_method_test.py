"""Try call_method with proper tuple args for IK Retargeter setup."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/call_method_test.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== call_method tests for IK Retargeter ===\n")
    
    retargeter = tools.create_asset("CallMethodTest", "/Game/MetaHumans/Retargeted", ue.IKRetargeter, None)
    if retargeter:
        f.write(f"Created: {retargeter.get_path_name()}\n")
        
        # Check has_source/target_ik_rig (they're methods)
        f.write("\n--- Checking has_source/target_ik_rig ---\n")
        try:
            has_src = retargeter.has_source_ik_rig()
            f.write(f"has_source_ik_rig(): {has_src}\n")
        except Exception as e:
            f.write(f"has_source_ik_rig() failed: {e}\n")
        
        try:
            has_tgt = retargeter.has_target_ik_rig()
            f.write(f"has_target_ik_rig(): {has_tgt}\n")
        except Exception as e:
            f.write(f"has_target_ik_rig() failed: {e}\n")
        
        # Try call_method with tuple args
        f.write("\n--- Trying call_method with tuple args ---\n")
        test_calls = [
            ("set_source_ik_rig", (None,)),
            ("set_target_ik_rig", (None,)),
            ("setup_source_target", (None, None)),
            ("assign_source_target", (None, None)),
        ]
        for method_name, args in test_calls:
            try:
                result = retargeter.call_method(method_name, args)
                f.write(f"  {method_name}{args}: {result}\n")
            except Exception as e:
                f.write(f"  {method_name}{args}: FAILED ({e})\n")
        
        # Try set_chain_settings_in_retarget_profile with correct signature
        f.write("\n--- Trying set_chain_settings_in_retarget_profile ---\n")
        try:
            # Need: source_chain_name, target_chain_name, settings
            result = retargeter.set_chain_settings_in_retarget_profile("mixamorig_Hips", "pelvis", {})
            f.write(f"  Result: {result}\n")
        except Exception as e:
            f.write(f"  Failed: {e}\n")
        
        # Try edit_property for source/target
        f.write("\n--- Trying edit_property for source/target ---\n")
        for prop in ["source_ik_rig", "target_ik_rig"]:
            try:
                result = retargeter.edit_property(prop, None)
                f.write(f"  edit_property({prop}): {result}\n")
            except Exception as e:
                f.write(f"  edit_property({prop}): FAILED ({e})\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
