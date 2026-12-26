"""Batch retarget idle + attack animations for Rama and Ravana using saved IK Retargeters."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/batch_retarget.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

def log(msg):
    with open(output_path, "a") as f:
        f.write(msg + "\n")

# Fighter configurations
FIGHTERS = {
    "Rama": {
        "source_mesh": "/Game/Fighters/Rama/Rama/SkeletalMeshes/Rama",
        "source_folder": "/Game/Fighters/Rama/Rama/SkeletalMeshes",
        "target_mesh": "/Game/MetaHumans/Gameplay/Mateo/Body/SKM_MH_Rama_BodyMesh",
        "retargeter": "/Game/MetaHumans/Retargeted/Rama_Retargeter",
        "verify_anims": ("RamaFighting_Idle", "RamaLead_Jab"),
        "output_folder": "/Game/MetaHumans/Retargeted/Rama/Retargeted",
    },
    "Ravana": {
        "source_mesh": "/Game/Fighters/Ravana/Ravana/SkeletalMeshes/Ravana",
        "source_folder": "/Game/Fighters/Ravana/Ravana/SkeletalMeshes",
        "target_mesh": "/Game/MetaHumans/Dominic/Body/SKM_MH_Ravana_BodyMesh",
        "retargeter": "/Game/MetaHumans/Retargeted/Ravana_Retargeter",
        "verify_anims": ("RavanaFighting_Idle", "RavanaLead_Jab"),
        "output_folder": "/Game/MetaHumans/Retargeted/Ravana/Retargeted",
    },
}

def collect_anims(folder):
    anims = []
    for asset_data in library.list_assets(folder, False):
        asset = library.load_asset(asset_data)
        if isinstance(asset, ue.AnimSequence):
            anims.append(asset.get_path_name())
    return anims

def retarget_fighter(name, cfg):
    log(f"\n=== Retargeting {name} ===")
    
    source_mesh = library.load_asset(cfg["source_mesh"])
    target_mesh = library.load_asset(cfg["target_mesh"])
    retargeter = library.load_asset(cfg["retargeter"])
    
    if not source_mesh:
        raise RuntimeError(f"Cannot load source mesh {cfg['source_mesh']}")
    if not target_mesh:
        raise RuntimeError(f"Cannot load target mesh {cfg['target_mesh']}")
    if not retargeter:
        raise RuntimeError(f"Cannot load retargeter {cfg['retargeter']}")
    
    # Create output folder
    library.make_directory(cfg["output_folder"])
    
    # Collect all animations
    all_anims = collect_anims(cfg["source_folder"])
    log(f"Found {len(all_anims)} animations in {cfg['source_folder']}")
    
    # Verify: one idle + one attack
    verify_names = cfg["verify_anims"]
    verify_paths = [p for p in all_anims if any(vn in p for vn in verify_names)]
    if len(verify_paths) != 2:
        raise RuntimeError(f"{name}: expected 2 verify anims ({verify_names}), found {verify_paths}")
    log(f"Verify animations: {verify_paths}")
    
    # Run batch retarget
    inputs = ue.IKRetargetBatchOperationInputs()
    inputs.assets_to_retarget = [library.find_asset_data(p) for p in all_anims]
    inputs.source_mesh = source_mesh
    inputs.target_mesh = target_mesh
    inputs.ik_retarget_asset = retargeter
    inputs.target_path = cfg["output_folder"]
    inputs.overwrite_existing_files = True
    
    log(f"Running batch retarget for {len(all_anims)} animations...")
    results = ue.IKRetargetEvaluationToolset.run_batch_retarget_with_results(inputs)
    
    success = [item for item in results if item.status == ue.IKRetargetBatchAssetStatus.RETARGETED]
    failed = [item for item in results if item.status != ue.IKRetargetBatchAssetStatus.RETARGETED]
    
    log(f"Retargeted: {len(success)}/{len(all_anims)}")
    if failed:
        log(f"Failed: {len(failed)}")
        for f_item in failed:
            log(f"  FAILED: {f_item.asset_name} - {f_item.status}")
    
    library.save_directory(cfg["output_folder"])
    log(f"Saved to: {cfg['output_folder']}")
    
    return len(success), len(all_anims)

# Main
log("=== BATCH RETARGET: Rama + Ravana ===")

total_success = 0
total_anims = 0

for name in ("Rama", "Ravana"):
    success, count = retarget_fighter(name, FIGHTERS[name])
    total_success += success
    total_anims += count

log(f"\n=== BATCH RETARGET COMPLETE ===")
log(f"Total: {total_success}/{total_anims} animations retargeted")
log(f"Rama output: /Game/MetaHumans/Retargeted/Rama/Retargeted")
log(f"Ravana output: /Game/MetaHumans/Retargeted/Ravana/Retargeted")
