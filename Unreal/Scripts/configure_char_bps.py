"""Configure Character Blueprints with skeletal mesh and animation blueprint."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/configure_char_bps.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

def log(msg):
    with open(output_path, "a") as f:
        f.write(msg + "\n")

# Rama Character BP configuration
rama_bp = library.load_asset("/Game/MetaHumans/Characters/BP_Rama")
rama_mesh = library.load_asset("/Game/MetaHumans/Authoring/MH_Rama")
rama_abp = library.load_asset("/Game/MetaHumans/Animation/Rama/Rama_AnimBlueprint")

# Ravana Character BP configuration
ravana_bp = library.load_asset("/Game/MetaHumans/Characters/BP_Ravana")
ravana_mesh = library.load_asset("/Game/MetaHumans/Authoring/MH_Ravana")
ravana_abp = library.load_asset("/Game/MetaHumans/Animation/Ravana/Ravana_AnimBlueprint")

for label, bp, mesh, abp in [
    ("Rama", rama_bp, rama_mesh, rama_abp),
    ("Ravana", ravana_bp, ravana_mesh, ravana_abp),
]:
    log(f"\n=== Configuring {label} Character BP ===")
    log(f"  BP: {bp.get_path_name() if bp else 'None'}")
    log(f"  Mesh: {mesh.get_path_name() if mesh else 'None'}")
    log(f"  AnimBP: {abp.get_path_name() if abp else 'None'}")
    
    if not bp or not mesh or not abp:
        log(f"  SKIPPED - missing assets")
        continue
    
    # Get the default object
    try:
        default_obj = bp.get_default_object()
        log(f"  Default object: {default_obj}")
    except Exception as e:
        log(f"  Error getting default object: {e}")
        continue
    
    # Try to find and configure the Mesh component
    try:
        # Look for Mesh component in the default object
        mesh_comp = None
        for name in dir(default_obj):
            if 'mesh' in name.lower() or 'Mesh' in name:
                try:
                    attr = getattr(default_obj, name)
                    if hasattr(attr, 'set_editor_property'):
                        mesh_comp = attr
                        log(f"  Found component: {name}")
                        break
                except:
                    pass
        
        if mesh_comp:
            try:
                mesh_comp.set_editor_property("SkeletalMesh", mesh)
                log(f"  Set SkeletalMesh on {label}")
            except Exception as e:
                log(f"  Could not set SkeletalMesh: {e}")
            
            try:
                mesh_comp.set_editor_property("AnimationMode", ue.EAnimationMode.AnimationBlueprint)
                log(f"  Set AnimationMode to AnimationBlueprint")
            except Exception as e:
                log(f"  Could not set AnimationMode: {e}")
            
            try:
                mesh_comp.set_editor_property("AnimClass", abp.get_class())
                log(f"  Set AnimClass on {label}")
            except Exception as e:
                log(f"  Could not set AnimClass: {e}")
        
        library.save_asset(bp.get_path_name())
        log(f"  Saved {bp.get_path_name()}")
    except Exception as e:
        log(f"  Error configuring {label}: {e}")

log(f"\n=== CONFIGURATION COMPLETE ===")
