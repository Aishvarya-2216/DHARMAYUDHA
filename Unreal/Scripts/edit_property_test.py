"""Try edit_property with notify_mode for IK Retargeter source/target."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/edit_property_test.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== edit_property with notify_mode ===\n")
    
    retargeter = tools.create_asset("EditPropTest", "/Game/MetaHumans/Retargeted", ue.IKRetargeter, None)
    if retargeter:
        f.write(f"Created: {retargeter.get_path_name()}\n")
        
        # Try edit_property with notify_mode for source/target
        f.write("\n--- Trying edit_property with notify_mode ---\n")
        # First, try to find valid notify_mode values
        notify_modes = []
        try:
            # Try common enum values
            for mode_name in ["RP_IMMEDIATE", "RP_DEFERRED", "RP_MANUAL", "RP_NONE"]:
                try:
                    mode = getattr(ue, mode_name, None)
                    if mode is not None:
                        notify_modes.append((mode_name, mode))
                except Exception:
                    pass
            f.write(f"Available notify modes: {notify_modes}\n")
        except Exception as e:
            f.write(f"Could not find notify modes: {e}\n")
        
        # Try with a dummy notify mode
        for mode_name, mode_val in [("RP_IMMEDIATE", 0), ("RP_DEFERRED", 1)]:
            for prop in ["source_ik_rig", "target_ik_rig"]:
                try:
                    result = retargeter.edit_property(prop, mode_val)
                    f.write(f"  edit_property({prop}, {mode_val}): {result}\n")
                except Exception as e:
                    f.write(f"  edit_property({prop}, {mode_val}): FAILED ({e})\n")
        
        # Try setting via modify_property
        f.write("\n--- Trying modify_property ---\n")
        for prop in ["source_ik_rig", "target_ik_rig"]:
            try:
                result = retargeter.modify_property(prop, None)
                f.write(f"  modify_property({prop}): {result}\n")
            except Exception as e:
                f.write(f"  modify_property({prop}): FAILED ({e})\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
