"""List all IK Retargeter properties and try full configuration."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/full_props.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== IK Retargeter full property list ===\n")
    
    retargeter = tools.create_asset("FullPropsTest", "/Game/MetaHumans/Retargeted", ue.IKRetargeter, None)
    if retargeter:
        f.write(f"Created: {retargeter.get_path_name()}\n")
        
        # Try to get all properties via various methods
        # Method 1: get_editor_property with common names
        f.write("\n--- Trying common property names ---\n")
        common_props = [
            "source_ik_rig", "target_ik_rig", "source_rig", "target_rig",
            "ik_rig_source", "ik_rig_target", "src_ik_rig", "tgt_ik_rig",
            "source_asset", "target_asset", "source_skeletal_mesh", "target_skeletal_mesh",
            "source_mesh", "target_mesh", "source_skeleton", "target_skeleton",
            "retarget_profile", "profile", "chain_map", "chain_settings",
            "retarget_settings", "settings", "ik_rigs"
        ]
        for prop in common_props:
            try:
                val = retargeter.get_editor_property(prop)
                f.write(f"  FOUND: {prop} = {val}\n")
            except Exception:
                pass
        
        # Method 2: try edit_property to enumerate properties
        f.write("\n--- Trying to enumerate via edit_property errors ---\n")
        # If edit_property gives "Failed to find property", we know it doesn't exist
        # If it gives a different error, the property might exist
        
        # Method 3: check the retarget profile approach
        f.write("\n--- Trying RetargetProfile with chain settings ---\n")
        try:
            profile = ue.RetargetProfile()
            # Set apply_chain_settings to True
            profile.set_editor_property("apply_chain_settings", True)
            # Set chain_settings with the mapping
            chain_settings = [
                ("mixamorig_Hips", "pelvis"),
                ("mixamorig_Spine", "spine_01"),
                ("mixamorig_Spine1", "spine_02"),
                ("mixamorig_Spine2", "spine_03"),
                ("mixamorig_Neck", "neck_01"),
                ("mixamorig_Head", "head"),
            ]
            profile.set_editor_property("chain_settings", chain_settings)
            
            result = retargeter.set_chain_settings_in_retarget_profile(
                "mixamorig_Hips", "pelvis", profile)
            f.write(f"  Result: {result}\n")
        except Exception as e:
            f.write(f"  FAILED: {e}\n")
        
        # Method 4: try calling retarget methods directly
        f.write("\n--- Trying retarget methods directly ---\n")
        for method in ["retarget_fk", "retarget_ik", "retarget_poses", "retarget_root"]:
            try:
                # These might need specific args
                result = retargeter.call_method(method, ())
                f.write(f"  {method}(): {result}\n")
            except Exception as e:
                f.write(f"  {method}(): FAILED ({e})\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
