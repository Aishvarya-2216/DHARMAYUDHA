"""Try setting chain map directly on IK Retargeter."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/set_chain_map.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== Setting Chain Map on IK Retargeter ===\n")
    
    retargeter = tools.create_asset("ChainMapTest", "/Game/MetaHumans/Retargeted", ue.IKRetargeter, None)
    if retargeter:
        f.write(f"Created: {retargeter.get_path_name()}\n")
        
        # Check chain_map and chain_settings properties
        for prop in ["chain_map", "chain_settings"]:
            try:
                val = retargeter.get_editor_property(prop)
                f.write(f"\n{prop}: {val}\n")
                f.write(f"  Type: {type(val)}\n")
                if hasattr(val, '__iter__'):
                    f.write(f"  Items: {list(val)[:10] if len(val) > 10 else val}\n")
            except Exception as e:
                f.write(f"\n{prop} getter failed: {e}\n")
        
        # Try calling set_chain_settings_in_retarget_profile
        f.write("\n--- Trying set_chain_settings_in_retarget_profile ---\n")
        try:
            result = retargeter.set_chain_settings_in_retarget_profile("test", {})
            f.write(f"Result: {result}\n")
        except Exception as e:
            f.write(f"Failed: {e}\n")
        
        # Try using call_method to invoke internal setters
        f.write("\n--- Trying call_method for source/target ---\n")
        for method_name in ["set_source_ik_rig", "set_target_ik_rig", "setup_source_target", 
                          "assign_source_target", "set_source_rig", "set_target_rig"]:
            try:
                result = retargeter.call_method(method_name, None, None)
                f.write(f"  {method_name}: {result}\n")
            except Exception as e:
                f.write(f"  {method_name}: FAILED ({e})\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
