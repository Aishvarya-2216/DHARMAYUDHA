"""Create IK Rigs using factory."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/create_ike_rigs.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== Creating IK Rigs ===\n")
    
    # Try IKRigDefinitionFactory
    try:
        factory = ue.IKRigDefinitionFactory()
        f.write(f"IKRigDefinitionFactory created: {factory}\n")
        f.write(f"Factory methods: {[m for m in dir(factory) if not m.startswith('_')]}\n")
    except Exception as e:
        f.write(f"IKRigDefinitionFactory creation failed: {e}\n")
    
    # Try create_new_ik_rig_asset
    try:
        rig = factory.create_new_ik_rig_asset("TestRig", "/Game/MetaHumans/Retargeted")
        f.write(f"\nIK Rig created: {rig}\n")
        if rig:
            f.write(f"  Path: {rig.get_path_name()}\n")
    except Exception as e:
        f.write(f"\ncreate_new_ik_rig_asset failed: {e}\n")
    
    # Try create_new
    try:
        rig2 = factory.create_new("TestRig2", "/Game/MetaHumans/Retargeted", ue.IKRigDefinition, None)
        f.write(f"\ncreate_new result: {rig2}\n")
    except Exception as e:
        f.write(f"\ncreate_new failed: {e}\n")
    
    # Try tools.create_asset with IKRigDefinition
    try:
        rig3 = tools.create_asset("TestRig3", "/Game/MetaHumans/Retargeted", ue.IKRigDefinition, None)
        f.write(f"\ntools.create_asset result: {rig3}\n")
        if rig3:
            f.write(f"  Path: {rig3.get_path_name()}\n")
            # Check solvers property
            try:
                solvers = rig3.get_editor_property("solvers")
                f.write(f"  Solvers: {solvers}\n")
            except Exception as e2:
                f.write(f"  solvers property failed: {e2}\n")
    except Exception as e:
        f.write(f"\ntools.create_asset for IKRigDefinition failed: {e}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
