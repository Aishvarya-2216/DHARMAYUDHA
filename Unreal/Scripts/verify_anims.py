"""Simple test - write output to file."""
import unreal as ue

library = ue.EditorAssetLibrary

with open("C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/verify_test_output.txt", "w") as f:
    f.write("STARTED\n")
    
    bp = library.load_asset("/Game/MetaHumans/Gameplay/Mateo/BP_Mateo")
    f.write(f"Rama BP: {bp}\n")
    
    anims = []
    for asset_data in library.list_assets("/Game/Fighters/Rama/Rama/SkeletalMeshes", True):
        asset = library.load_asset(asset_data)
        if isinstance(asset, ue.AnimSequence):
            anims.append(asset)
    
    f.write(f"Rama anims found: {len(anims)}\n")
    for a in anims[:5]:
        f.write(f"  {a.get_name()}\n")
    
    bp2 = library.load_asset("/Game/MetaHumans/Dominic/BP_Dominic")
    f.write(f"Ravana BP: {bp2}\n")
    
    anims2 = []
    for asset_data in library.list_assets("/Game/Fighters/Ravana/Ravana/SkeletalMeshes", True):
        asset = library.load_asset(asset_data)
        if isinstance(asset, ue.AnimSequence):
            anims2.append(asset)
    
    f.write(f"Ravana anims found: {len(anims2)}\n")
    for a in anims2[:5]:
        f.write(f"  {a.get_name()}\n")
    
    f.write("COMPLETED\n")
