"""Check IK Retargeter API for manual chain setup."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/ikretargeter_api.txt"
if os.path.exists(output_path):
    os.remove(output_path)

with open(output_path, "w") as f:
    f.write("=== IK Retargeter API ===\n")
    
    ire = getattr(ue, 'IKRetargeter', None)
    if ire:
        methods = [m for m in dir(ire) if not m.startswith('_')]
        f.write(f"IKRetargeter methods: {methods}\n")
    else:
        f.write("IKRetargeter not found\n")
    
    f.write(f"\n=== All IK Rig assets ===\n")
    library = ue.EditorAssetLibrary
    all_rigs = library.list_assets("/Game", True, False)
    f.write(f"Total assets under /Game: {len(all_rigs)}\n")
    
    # Filter for IK Rigs
    rig_assets = []
    for a in all_rigs:
        asset = library.load_asset(a)
        if isinstance(asset, ue.IKRigDefinition):
            rig_assets.append(a)
    f.write(f"IK Rig assets found: {len(rig_assets)}\n")
    for r in rig_assets[:30]:
        f.write(f"  {r}\n")
    
    f.write(f"\n=== Characterization / Retarget assets ===\n")
    for pattern in ["/Game/MetaHumans/Gameplay", "/Game/Animation", "/Game/Retargeting"]:
        assets = library.list_assets(pattern, True, False)
        retargeters = []
        for a in assets:
            asset = library.load_asset(a)
            if isinstance(asset, ue.IKRetargeter):
                retargeters.append(a)
        f.write(f"{pattern}: {len(retargeters)} IKRetargeters\n")
        for a in retargeters[:10]:
            f.write(f"  {a}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
