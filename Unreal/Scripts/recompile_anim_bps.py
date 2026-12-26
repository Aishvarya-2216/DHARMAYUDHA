"""Recompile Animation Blueprints and try to set up basic anim graph."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/recompile_anim_bps.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

def log(msg):
    with open(output_path, "a") as f:
        f.write(msg + "\n")

# Recompile Animation Blueprints
for bp_path in [
    "/Game/MetaHumans/Animation/Rama/Rama_AnimBlueprint",
    "/Game/MetaHumans/Animation/Ravana/Ravana_AnimBlueprint",
]:
    anim_bp = library.load_asset(bp_path)
    if not anim_bp:
        log(f"Could not load {bp_path}")
        continue
    
    log(f"\n=== Recompiling {bp_path} ===")
    
    try:
        # Try to recompile the blueprint
        recompile_result = ue.EditorBlueprintCompileUtils.compile_blueprint(anim_bp)
        log(f"  Compile result: {recompile_result}")
    except Exception as e:
        log(f"  Compiler utils error: {e}")
    
    try:
        # Alternative: use blueprint compile subsystem
        subsystem = ue.get_editor_subsystem(ue.EditorBlueprintCompileSubsystem)
        subsystem.compile_blueprint(anim_bp)
        log(f"  Subsystem compile: success")
    except Exception as e:
        log(f"  Subsystem compile error: {e}")
    
    library.save_asset(bp_path)
    log(f"  Saved")

log(f"\n=== RECOMPILE COMPLETE ===")
