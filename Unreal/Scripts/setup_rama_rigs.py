"""Create IK Rigs and IK Retargeter for Rama using controller API (fixed v3)."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/rama_rig_setup3.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

OUTPUT_FOLDER = "/Game/MetaHumans/Retargeted"
library.make_directory(OUTPUT_FOLDER)

# Bone mappings: Mixamo prototype -> MetaHuman Unreal
SOURCE_BONES = {
    "hips": "mixamorig_Hips", "spine": "mixamorig_Spine", "spine1": "mixamorig_Spine1",
    "spine2": "mixamorig_Spine2", "neck": "mixamorig_Neck", "head": "mixamorig_Head",
    "left_shoulder": "mixamorig_LeftShoulder", "left_arm": "mixamorig_LeftArm",
    "left_forearm": "mixamorig_LeftForeArm", "left_hand": "mixamorig_LeftHand",
    "right_shoulder": "mixamorig_RightShoulder", "right_arm": "mixamorig_RightArm",
    "right_forearm": "mixamorig_RightForeArm", "right_hand": "mixamorig_RightHand",
    "left_upleg": "mixamorig_LeftUpLeg", "left_leg": "mixamorig_LeftLeg",
    "left_foot": "mixamorig_LeftFoot", "left_toe": "mixamorig_LeftToeBase",
    "right_upleg": "mixamorig_RightUpLeg", "right_leg": "mixamorig_RightLeg",
    "right_foot": "mixamorig_RightFoot", "right_toe": "mixamorig_RightToeBase",
}

TARGET_BONES = {
    "hips": "pelvis", "spine": "spine_01", "spine1": "spine_02", "spine2": "spine_03",
    "neck": "neck_01", "head": "head",
    "left_shoulder": "clavicle_l", "left_arm": "upperarm_l",
    "left_forearm": "lowerarm_l", "left_hand": "hand_l",
    "right_shoulder": "clavicle_r", "right_arm": "upperarm_r",
    "right_forearm": "lowerarm_r", "right_hand": "hand_r",
    "left_upleg": "upperleg_l", "left_leg": "lowerleg_l",
    "left_foot": "foot_l", "left_toe": "toe_l",
    "right_upleg": "upperleg_r", "right_leg": "lowerleg_r",
    "right_foot": "foot_r", "right_toe": "toe_r",
}

# Major retarget chains: (chain_name, src_start_key, src_end_key, tgt_start_key, tgt_end_key)
MAJOR_CHAINS = [
    ("Spine", "spine", "spine2", "spine", "spine2"),
    ("LeftArm", "left_arm", "left_hand", "left_arm", "left_hand"),
    ("RightArm", "right_arm", "right_hand", "right_arm", "right_hand"),
    ("LeftLeg", "left_upleg", "left_foot", "left_upleg", "left_foot"),
    ("RightLeg", "right_upleg", "right_foot", "right_upleg", "right_foot"),
    ("Neck", "neck", "neck", "neck", "neck"),
    ("Head", "head", "head", "head", "head"),
]

SOURCE_MESH = "/Game/Fighters/Rama/Rama/SkeletalMeshes/Rama"
TARGET_MESH = "/Game/MetaHumans/Gameplay/Mateo/Body/SKM_MH_Rama_BodyMesh"

def log(msg):
    with open(output_path, "a") as f:
        f.write(msg + "\n")

def create_ik_rig(name):
    path = OUTPUT_FOLDER + "/" + name
    if library.does_asset_exist(path):
        rig = library.load_asset(path)
    else:
        rig = tools.create_asset(name, OUTPUT_FOLDER, ue.IKRigDefinition, None)
    if not rig:
        raise RuntimeError(f"Failed to create IK Rig {name}")
    ctrl = ue.IKRigController.get_controller(rig)
    if not ctrl:
        raise RuntimeError(f"Failed to get controller for {name}")
    return rig, ctrl

def setup_ik_rig(rig, ctrl, mesh_path, label, bone_names):
    """Set skeleton, add chains, set root on an IK Rig."""
    log(f"\n--- Setting up {label} IK Rig ---")
    
    mesh = library.load_asset(mesh_path)
    if not mesh:
        raise RuntimeError(f"Cannot load mesh {mesh_path}")
    if not ctrl.set_skeletal_mesh(mesh):
        raise RuntimeError(f"Failed to set skeletal mesh on {label} rig")
    log(f"  Set skeletal mesh: {mesh_path}")
    
    # Add retarget chains using THIS rig's bone names
    for chain_name, src_key, src_end_key, tgt_key, tgt_end_key in MAJOR_CHAINS:
        start_bone = bone_names[src_key]
        end_bone = bone_names[src_end_key]
        try:
            # GoalName can be NAME_None - pass empty string
            result = ctrl.add_retarget_chain(
                ue.Name(chain_name),
                ue.Name(start_bone),
                ue.Name(end_bone),
                ue.Name("")  # Empty name = None
            )
            if result == ue.Name("") or result == ue.Name(None):
                log(f"  WARNING: Failed to add chain {chain_name}, got: {result}")
            else:
                log(f"  Added chain: {chain_name} ({start_bone} -> {end_bone})")
        except Exception as e:
            log(f"  ERROR adding chain {chain_name}: {e}")
    
    # Set retarget root (pelvis) and root motion bone
    root_bone = bone_names["hips"]
    try:
        ctrl.set_retarget_root(ue.Name(root_bone))
        log(f"  Set retarget root: {root_bone}")
    except Exception as e:
        log(f"  ERROR setting retarget root: {e}")
    
    try:
        ctrl.set_root_motion_bone(ue.Name(root_bone))
        log(f"  Set root motion bone: {root_bone}")
    except Exception as e:
        log(f"  ERROR setting root motion bone: {e}")
    
    # Verify
    chains = ctrl.get_retarget_chains()
    log(f"  Chains in rig: {len(chains)}")
    root = ctrl.get_root_motion_bone()
    log(f"  Root motion bone: {root}")

def setup_retargeter(name, source_rig, target_rig, source_mesh, target_mesh):
    """Create and configure an IK Retargeter."""
    log(f"\n--- Setting up {name} retargeter ---")
    
    path = OUTPUT_FOLDER + "/" + name
    if library.does_asset_exist(path):
        rtg = library.load_asset(path)
    else:
        rtg = tools.create_asset(name, OUTPUT_FOLDER, ue.IKRetargeter, None)
    if not rtg:
        raise RuntimeError(f"Failed to create IK Retargeter {name}")
    
    ctrl = ue.IKRetargeterController.get_controller(rtg)
    if not ctrl:
        raise RuntimeError(f"Failed to get controller for {name}")
    
    # Set source and target IK Rigs
    ctrl.set_ik_rig(ue.RetargetSourceOrTarget.SOURCE, source_rig)
    log(f"  Set source IK Rig: {source_rig.get_name()}")
    ctrl.set_ik_rig(ue.RetargetSourceOrTarget.TARGET, target_rig)
    log(f"  Set target IK Rig: {target_rig.get_name()}")
    
    # Add default ops and assign IK Rigs to ops
    ctrl.add_default_ops()
    log(f"  Added default ops")
    
    ctrl.assign_ik_rig_to_all_ops(ue.RetargetSourceOrTarget.SOURCE, source_rig)
    log(f"  Assigned source IK Rig to all ops")
    ctrl.assign_ik_rig_to_all_ops(ue.RetargetSourceOrTarget.TARGET, target_rig)
    log(f"  Assigned target IK Rig to all ops")
    
    # Set chain mappings
    for chain_name, src_key, src_end_key, tgt_key, tgt_end_key in MAJOR_CHAINS:
        try:
            ctrl.set_source_chain(
                ue.Name(chain_name),
                ue.Name(chain_name),
                ue.Name("")  # Empty op name
            )
            log(f"  Set chain mapping: {chain_name}")
        except Exception as e:
            log(f"  ERROR setting chain {chain_name}: {e}")
    
    # Validate
    report = ctrl.validate_retargeter(source_mesh, target_mesh)
    log(f"  Validation: is_ready={report.is_ready}")
    if hasattr(report, 'errors') and report.errors:
        log(f"  Errors: {report.errors}")
    if hasattr(report, 'warnings') and report.warnings:
        log(f"  Warnings: {report.warnings}")
    
    # Save
    library.save_loaded_asset(rtg)
    log(f"  Saved retargeter: {rtg.get_path_name()}")
    
    return rtg, ctrl

# Main
log("=== Rama IK Rig + Retargeter Setup ===")

# 1. Source IK Rig (prototype - uses mixamorig bones)
source_rig, source_ctrl = create_ik_rig("Rama_SourceIKRig")
setup_ik_rig(source_rig, source_ctrl, SOURCE_MESH, "Source (Rama Prototype)", SOURCE_BONES)

# 2. Target IK Rig (MetaHuman - uses Unreal bones)
target_rig, target_ctrl = create_ik_rig("Rama_TargetIKRig")
setup_ik_rig(target_rig, target_ctrl, TARGET_MESH, "Target (Rama MetaHuman)", TARGET_BONES)

# 3. IK Retargeter
rtg, rtg_ctrl = setup_retargeter(
    "Rama_Retargeter",
    source_rig, target_rig,
    library.load_asset(SOURCE_MESH),
    library.load_asset(TARGET_MESH)
)

log(f"\n=== DONE ===")
log(f"Source Rig: {source_rig.get_path_name()}")
log(f"Target Rig: {target_rig.get_path_name()}")
log(f"Retargeter: {rtg.get_path_name()}")
