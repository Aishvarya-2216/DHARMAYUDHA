"""Check all available methods/properties for IK Rig and IK Retargeter config."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/full_api_check.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== IK Rig Definition API ===\n")
    rig = tools.create_asset("APITestRig", "/Game/MetaHumans/Retargeted", ue.IKRigDefinition, None)
    if rig:
        # All methods
        methods = [m for m in dir(rig) if not m.startswith('_')]
        f.write(f"All methods: {methods}\n")
        
        # Try to find skeleton-related methods
        f.write(f"\nMethods with 'skeleton': {[m for m in methods if 'skeleton' in m.lower()]}\n")
        f.write(f"Methods with 'bone': {[m for m in methods if 'bone' in m.lower()]}\n")
        f.write(f"Methods with 'chain': {[m for m in methods if 'chain' in m.lower()]}\n")
        f.write(f"Methods with 'solver': {[m for m in methods if 'solver' in m.lower()]}\n")
        
        # Try get_editor_property for skeleton-like props
        f.write(f"\nTrying skeleton-related properties:\n")
        for prop in ["skeleton", "Skeleton", "skeleton_asset", "source_skeleton", "target_skeleton"]:
            try:
                val = rig.get_editor_property(prop)
                f.write(f"  {prop}: {val}\n")
            except Exception:
                pass
    
    f.write(f"\n=== IK Retargeter API ===\n")
    retargeter = tools.create_asset("APITestRetargeter", "/Game/MetaHumans/Retargeted", ue.IKRetargeter, None)
    if retargeter:
        methods = [m for m in dir(retargeter) if not m.startswith('_')]
        f.write(f"All methods: {methods}\n")
        
        f.write(f"\nMethods with 'source': {[m for m in methods if 'source' in m.lower()]}\n")
        f.write(f"Methods with 'target': {[m for m in methods if 'target' in m.lower()]}\n")
        f.write(f"Methods with 'rig': {[m for m in methods if 'rig' in m.lower()]}\n")
        f.write(f"Methods with 'chain': {[m for m in methods if 'chain' in m.lower()]}\n")
        f.write(f"Methods with 'profile': {[m for m in methods if 'profile' in m.lower()]}\n")
        
        # Try get_editor_property
        f.write(f"\nTrying source/target properties:\n")
        for prop in ["source_ik_rig", "target_ik_rig", "source", "target", "source_rig", "target_rig"]:
            try:
                val = retargeter.get_editor_property(prop)
                f.write(f"  {prop}: {val}\n")
            except Exception:
                pass

with open(output_path, "a") as f:
    f.write("\nDONE\n")
