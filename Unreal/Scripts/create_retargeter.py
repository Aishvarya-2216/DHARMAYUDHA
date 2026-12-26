"""Create IK Retargeter with manual chain mappings."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/create_retargeter.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== Creating IK Retargeter ===\n")
    
    # Check if we can create IK Retargeter assets
    # Try to find the factory
    try:
        factory = ue.IKRetargeterFactory()
        f.write(f"IKRetargeterFactory created: {factory}\n")
    except Exception as e:
        f.write(f"IKRetargeterFactory creation failed: {e}\n")
    
    # Try to check available asset tools for retargeter creation
    f.write(f"\nAssetTools methods: {[m for m in dir(tools) if 'retarget' in m.lower() or 'ik' in m.lower()]}\n")
    
    # Try creating an IK Retargeter
    folder = "/Game/MetaHumans/Retargeted"
    library.make_directory(folder)
    
    try:
        retargeter = tools.create_asset(
            "TestRetargeter",
            folder,
            ue.IKRetargeter,
            None  # No factory for create_asset
        )
        f.write(f"\nRetargeter created: {retargeter}\n")
        if retargeter:
            f.write(f"  Path: {retargeter.get_path_name()}\n")
            f.write(f"  Has source IK rig: {retargeter.has_source_ik_rig}\n")
            f.write(f"  Has target IK rig: {retargeter.has_target_ik_rig}\n")
    except Exception as e:
        f.write(f"\nRetargeter creation failed: {e}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
