"""Test legacy Animation Retargeter as alternative to IK Retargeter."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/legacy_retargeter_test.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== Legacy Animation Retargeter test ===\n")
    
    # Check if legacy retargeter classes exist
    f.write("\n--- Checking for legacy retargeter classes ---\n")
    legacy_classes = [
        "AnimationRetargeter",
        "RetargetAsset",
        "RetargetSequence",
        "RetargetProfile",
    ]
    for cls_name in legacy_classes:
        cls = getattr(ue, cls_name, None)
        if cls:
            f.write(f"  FOUND: {cls_name}\n")
        else:
            f.write(f"  NOT FOUND: {cls_name}\n")
    
    # Try creating a legacy retargeter
    f.write("\n--- Trying to create legacy retargeter ---\n")
    try:
        # Check if there's a factory
        if hasattr(ue, "AnimationRetargeterFactory"):
            factory = ue.AnimationRetargeterFactory()
            f.write(f"  AnimationRetargeterFactory created: {factory}\n")
        else:
            f.write("  No AnimationRetargeterFactory found\n")
    except Exception as e:
        f.write(f"  Factory creation failed: {e}\n")
    
    # Try creating via asset tools
    f.write("\n--- Trying asset tools create_asset ---\n")
    try:
        retargeter = tools.create_asset(
            "LegacyRetargetTest",
            "/Game/MetaHumans/Retargeted",
            ue.AnimationRetargeter,
            None
        )
        f.write(f"  Created: {retargeter}\n")
        if retargeter:
            f.write(f"  Path: {retargeter.get_path_name()}\n")
    except Exception as e:
        f.write(f"  Creation failed: {e}\n")
    
    # Check what methods exist on legacy retargeter
    f.write("\n--- Checking legacy retargeter methods ---\n")
    if "retargeter" in dir() and retargeter:
        methods = [m for m in dir(retargeter) if not m.startswith('_')]
        f.write(f"  Methods: {methods}\n")
        
        # Check for chain mapping methods
        f.write(f"  Chain-related: {[m for m in methods if 'chain' in m.lower() or 'retarget' in m.lower() or 'bone' in m.lower()]}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
