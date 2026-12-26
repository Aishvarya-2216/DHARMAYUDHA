"""Verify retargeted animation clips exist and check basic properties."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/verify_retargeted.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

def log(msg):
    with open(output_path, "a") as f:
        f.write(msg + "\n")

def check_retargeted_anims(name, folder, source_anim_names):
    log(f"\n=== Checking {name} retargeted animations ===")
    
    anims = []
    for asset_data in library.list_assets(folder, False):
        asset = library.load_asset(asset_data)
        if isinstance(asset, ue.AnimSequence):
            anims.append(asset)
    
    log(f"Found {len(anims)} retargeted animations in {folder}")
    
    # Check verify animations (idle + attack)
    for anim_name in source_anim_names:
        matching = [a for a in anims if anim_name in a.get_name()]
        if matching:
            anim = matching[0]
            log(f"  {anim_name}:")
            log(f"    Path: {anim.get_path_name()}")
            log(f"    Length: {anim.get_play_length():.3f}s")
            
            try:
                fps = anim.get_frame_rate()
                log(f"    FPS: {fps}")
            except Exception:
                log(f"    FPS: N/A")
            
            try:
                skel = anim.get_skeleton()
                log(f"    Skeleton: {skel.get_path_name() if skel else 'None'}")
            except Exception as e:
                log(f"    Skeleton error: {e}")
        else:
            log(f"  {anim_name}: NOT FOUND")
    
    log(f"\n  All retargeted animations:")
    for a in sorted(anims, key=lambda x: x.get_name()):
        log(f"    {a.get_name()} ({a.get_play_length():.3f}s)")

# Rama
check_retargeted_anims("Rama", "/Game/MetaHumans/Retargeted/Rama/Retargeted",
    ("RamaFighting_Idle", "RamaLead_Jab"))

# Ravana
check_retargeted_anims("Ravana", "/Game/MetaHumans/Retargeted/Ravana/Retargeted",
    ("RavanaFighting_Idle", "RavanaLead_Jab"))

log("\n=== VERIFICATION COMPLETE ===")
