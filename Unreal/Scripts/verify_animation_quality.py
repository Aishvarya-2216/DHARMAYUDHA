"""Verify retargeted animation quality: root motion, foot planting, wrist orientation."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/animation_quality_verify.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

def log(msg):
    with open(output_path, "a") as f:
        f.write(msg + "\n")

# MetaHuman skeleton bone names (from IK rig setup)
FOOT_BONES = ["foot_l", "foot_r"]
WRIST_BONES = ["hand_l", "hand_r"]
PELVIS_BONE = "pelvis"
SPINE_BONE = "spine_01"
HEAD_BONE = "head"

def analyze_animation(anim, name):
    """Analyze animation quality metrics."""
    log(f"\n=== {name} ===")
    log(f"  Path: {anim.get_path_name()}")
    log(f"  Length: {anim.get_play_length():.3f}s")
    log(f"  Frames: {anim.get_number_of_frames() if hasattr(anim, 'get_number_of_frames') else 'N/A'}")
    
    try:
        skel = anim.get_skeleton()
        log(f"  Skeleton: {skel.get_path_name() if skel else 'None'}")
    except Exception as e:
        log(f"  Skeleton error: {e}")
    
    # Check root motion
    try:
        root_motion = anim.has_root_motion()
        log(f"  Has root motion: {root_motion}")
    except Exception as e:
        log(f"  Root motion check error: {e}")
    
    # Check if animation is additive
    try:
        is_additive = anim.is_additive()
        log(f"  Is additive: {is_additive}")
    except Exception:
        pass
    
    # Sample poses to check foot planting and wrist positions
    try:
        # Get the pose at various time points
        num_samples = 10
        duration = anim.get_play_length()
        
        foot_movement = {bone: [] for bone in FOOT_BONES}
        wrist_movement = {bone: [] for bone in WRIST_BONES}
        pelvis_positions = []
        
        for i in range(num_samples + 1):
            time = duration * (i / num_samples)
            try:
                # Evaluate pose at time
                pose = anim.evaluate(time)  # This may not exist in all versions
                if pose:
                    for bone in FOOT_BONES:
                        try:
                            transform = pose.get_local_transform(bone)
                            foot_movement[bone].append(transform.get_translation())
                        except:
                            pass
                    for bone in WRIST_BONES:
                        try:
                            transform = pose.get_local_transform(bone)
                            wrist_movement[bone].append(transform.get_translation())
                        except:
                            pass
                    try:
                        pelvis_transform = pose.get_local_transform(PELVIS_BONE)
                        pelvis_positions.append(pelvis_transform.get_translation())
                    except:
                        pass
            except Exception as e:
                log(f"  Pose evaluation error at {time:.2f}s: {e}")
                break
        
        # Report foot movement (for planting check)
        for bone in FOOT_BONES:
            positions = foot_movement[bone]
            if len(positions) > 1:
                min_z = min(p.z for p in positions)
                max_z = max(p.z for p in positions)
                z_range = max_z - min_z
                log(f"  {bone} Z range: {z_range:.4f} cm (lower = more planted)")
        
        # Report wrist movement
        for bone in WRIST_BONES:
            positions = wrist_movement[bone]
            if len(positions) > 1:
                log(f"  {bone} positions sampled: {len(positions)}")
        
        # Report pelvis movement
        if len(pelvis_positions) > 1:
            z_vals = [p.z for p in pelvis_positions]
            log(f"  Pelvis Z range: {max(z_vals) - min(z_vals):.4f} cm")
    except Exception as e:
        log(f"  Pose sampling error: {e}")

# Check Rama animations
rama_folder = "/Game/MetaHumans/Retargeted/Rama/Retargeted"
rama_anims = []
for asset_data in library.list_assets(rama_folder, False):
    asset = library.load_asset(asset_data)
    if isinstance(asset, ue.AnimSequence):
        rama_anims.append(asset)

log(f"\n{'='*60}")
log(f"RAMA ANIMATION QUALITY CHECK ({len(rama_anims)} animations)")
log(f"{'='*60}")

for anim in sorted(rama_anims, key=lambda x: x.get_name()):
    analyze_animation(anim, anim.get_name())

# Check Ravana animations
ravana_folder = "/Game/MetaHumans/Retargeted/Ravana/Retargeted"
ravana_anims = []
for asset_data in library.list_assets(ravana_folder, False):
    asset = library.load_asset(asset_data)
    if isinstance(asset, ue.AnimSequence):
        ravana_anims.append(asset)

log(f"\n{'='*60}")
log(f"RAVANA ANIMATION QUALITY CHECK ({len(ravana_anims)} animations)")
log(f"{'='*60}")

for anim in sorted(ravana_anims, key=lambda x: x.get_name()):
    analyze_animation(anim, anim.get_name())

log(f"\n=== ANIMATION QUALITY CHECK COMPLETE ===")
