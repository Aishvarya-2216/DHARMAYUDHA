"""Try modify_property with callable and check IK Retargeter internal properties."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/modify_prop_test.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== modify_property and internal properties ===\n")
    
    retargeter = tools.create_asset("ModifyPropTest", "/Game/MetaHumans/Retargeted", ue.IKRetargeter, None)
    if retargeter:
        f.write(f"Created: {retargeter.get_path_name()}\n")
        
        # Try modify_property with a callable
        f.write("\n--- modify_property with callable ---\n")
        def dummy_func():
            pass
        
        for prop in ["source_ik_rig", "target_ik_rig"]:
            try:
                result = retargeter.modify_property(prop, dummy_func)
                f.write(f"  modify_property({prop}, func): {result}\n")
            except Exception as e:
                f.write(f"  modify_property({prop}, func): FAILED ({e})\n")
        
        # Check if there are any properties at all
        f.write("\n--- Checking for any IK-related properties ---\n")
        for prop in ["source_rig", "target_rig", "src_rig", "tgt_rig", 
                    "ik_rig", "ik_rigs", "source", "target",
                    "retarget_profile", "profile", "chain_map", "chain_settings"]:
            try:
                val = retargeter.get_editor_property(prop)
                f.write(f"  {prop}: {val}\n")
            except Exception:
                pass
        
        # Try the RetargetProfile approach
        f.write("\n--- Trying RetargetProfile struct ---\n")
        try:
            # The error said RetargetProfile has 12 initialization parameters
            # Let's try creating one
            profile = ue.RetargetProfile()
            f.write(f"  RetargetProfile created: {profile}\n")
            # Try setting chain settings with it
            result = retargeter.set_chain_settings_in_retarget_profile("mixamorig_Hips", "pelvis", profile)
            f.write(f"  set_chain_settings result: {result}\n")
        except Exception as e:
            f.write(f"  RetargetProfile approach FAILED: {e}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
