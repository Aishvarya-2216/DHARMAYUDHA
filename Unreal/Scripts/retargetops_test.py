"""Try RetargetOps property and cleanup test assets."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/retargetops_test.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== RetargetOps approach ===\n")
    
    retargeter = tools.create_asset("RetargetOpsTest", "/Game/MetaHumans/Retargeted", ue.IKRetargeter, None)
    if retargeter:
        f.write(f"Created: {retargeter.get_path_name()}\n")
        
        # Check RetargetOps property
        for prop in ["retarget_ops", "RetargetOps", "retarget_ops_asset", "retarget_ops_class"]:
            try:
                val = retargeter.get_editor_property(prop)
                f.write(f"\n{prop}: {val}\n")
                f.write(f"  Type: {type(val)}\n")
            except Exception as e:
                f.write(f"\n{prop}: FAILED ({e})\n")
        
        # Check if there's a way to set the profile
        f.write("\n--- Trying get_global_settings_from_retarget_profile ---\n")
        try:
            global_settings = retargeter.get_global_settings_from_retarget_profile()
            f.write(f"  global_settings: {global_settings}\n")
        except Exception as e:
            f.write(f"  FAILED: {e}\n")
        
        f.write("\n--- Trying get_chain_settings_from_retarget_profile ---\n")
        try:
            chain_settings = retargeter.get_chain_settings_from_retarget_profile()
            f.write(f"  chain_settings: {chain_settings}\n")
        except Exception as e:
            f.write(f"  FAILED: {e}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
