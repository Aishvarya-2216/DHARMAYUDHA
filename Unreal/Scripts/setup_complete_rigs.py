"""Complete Rama + Ravana IK Rig + Retargeter setup with correct bone names."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/complete_setup.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

OUTPUT_FOLDER = "/Game/MetaHumans/Retargeted"
library.make_directory(OUTPUT_FOLDER)

# Bone mappings for Rama
SOURCE_BONES_RAMA = {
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

TARGET_BONES_RAMA = {
    "hips": "pelvis", "spine": "spine_01", "spine1": "spine_02", "spine2": "spine_03",
    "neck": "neck_01", "head": "head",
    "left_shoulder": "clavicle_l", "left_arm": "upperarm_l",
    "left_forearm": "lowerarm_l", "left_hand": "hand_l",
    "right_shoulder": "clavicle_r", "right_arm": "upperarm_r",
    "right_forearm": "lowerarm_r", "right_hand": "hand_r",
    "left_upleg": "thigh_l", "left_leg": "calf_l",
    "left_foot": "foot_l", "left_toe": "foot_l",
    "right_upleg": "thigh_r", "right_leg": "calf_r",
    "right_foot": "foot_r", "right_toe": "foot_r",
}

# Bone mappings for Ravana
SOURCE_BONES_RAVANA = {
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

TARGET_BONES_RAVANA = {
    "hips": "pelvis", "spine": "spine_01", "spine1": "spine_02", "spine2": "spine_03",
    "neck": "neck_01", "head": "head",
    "left_shoulder": "clavicle_l", "left_arm": "upperarm_l",
    "left_forearm": "lowerarm_l", "left_hand": "hand_l",
    "right_shoulder": "clavicle_r", "right_arm": "upperarm_r",
    "right_forearm": "lowerarm_r", "right_hand": "hand_r",
    "left_upleg": "thigh_l", "left_leg": "calf_l",
    "left_foot": "foot_l", "left_toe": "foot_l",
    "right_upleg": "thigh_r", "right_leg": "calf_r",
    "right_foot": "foot_r", "right_toe": "foot_r",
}

MAJOR_CHAINS = [
    ("Spine", "spine", "spine2", "spine", "spine2"),
    ("LeftArm", "left_arm", "left_hand", "left_arm", "left_hand"),
    ("RightArm", "right_arm", "right_hand", "right_arm", "right_hand"),
    ("LeftLeg", "left_upleg", "left_foot", "left_upleg", "left_foot"),
    ("RightLeg", "right_upleg", "right_foot", "right_upleg", "right_foot"),
    ("Neck", "neck", "neck", "neck", "neck"),
    ("Head", "head", "head", "head", "head"),
]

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
    log(f"\n--- Setting up {label} IK Rig ---")
    mesh = library.load_asset(mesh_path)
    if not mesh:
        raise RuntimeError(f"Cannot load mesh {mesh_path}")
    if not ctrl.set_skeletal_mesh(mesh):
        raise RuntimeError(f"Failed to set skeletal mesh on {label} rig")
    log(f"  Set skeletal mesh: {mesh_path}")
    
    for chain_name, src_key, src_end_key, tgt_key, tgt_end_key in MAJOR_CHAINS:
        start_bone = bone_names[src_key]
        end_bone = bone_names[src_end_key]
        try:
            result = ctrl.add_retarget_chain(
                ue.Name(chain_name),
                ue.Name(start_bone),
                ue.Name(end_bone),
                ue.Name("")
            )
            if str(result) == "":
                log(f"  WARNING: Chain {chain_name} may not have been added")
            else:
                log(f"  Added chain: {chain_name} ({start_bone} -> {end_bone})")
        except Exception as e:
            log(f"  ERROR adding chain {chain_name}: {e}")
    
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
    
    chains = ctrl.get_retarget_chains()
    log(f"  Chains in rig: {len(chains)}")
    root = ctrl.get_root_motion_bone()
    log(f"  Root motion bone: {root}")

def setup_retargeter(name, source_rig, target_rig, source_mesh, target_mesh):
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
    
    ctrl.set_ik_rig(ue.RetargetSourceOrTarget.SOURCE, source_rig)
    log(f"  Set source IK Rig: {source_rig.get_name()}")
    ctrl.set_ik_rig(ue.RetargetSourceOrTarget.TARGET, target_rig)
    log(f"  Set target IK Rig: {target_rig.get_name()}")
    
    ctrl.add_default_ops()
    log(f"  Added default ops")
    
    ctrl.assign_ik_rig_to_all_ops(ue.RetargetSourceOrTarget.SOURCE, source_rig)
    log(f"  Assigned source IK Rig to all ops")
    ctrl.assign_ik_rig_to_all_ops(ue.RetargetSourceOrTarget.TARGET, target_rig)
    log(f"  Assigned target IK Rig to all ops")
    
    for chain_name, src_key, src_end_key, tgt_key, tgt_end_key in MAJOR_CHAINS:
        try:
            ctrl.set_source_chain(
                ue.Name(chain_name),
                ue.Name(chain_name),
                ue.Name("")
            )
            log(f"  Set chain mapping: {chain_name}")
        except Exception as e:
            log(f"  ERROR setting chain {chain_name}: {e}")
    
    report = ctrl.validate_retargeter(source_mesh, target_mesh)
    log(f"  Validation: is_ready={report.is_ready}")
    if hasattr(report, 'errors') and report.errors:
        log(f"  Errors: {report.errors}")
    if hasattr(report, 'warnings') and report.warnings:
        log(f"  Warnings: {report.warnings}")
    
    library.save_loaded_asset(rtg)
    log(f"  Saved retargeter: {rtg.get_path_name()}")
    return rtg, ctrl

# ========== RAMA SETUP ==========
log("=== RAMA SETUP ===")
source_rig_rama, source_ctrl_rama = create_ik_rig("Rama_SourceIKRig")
setup_ik_rig(source_rig_rama, source_ctrl_rama, 
    "/Game/Fighters/Rama/Rama/SkeletalMeshes/Rama", "Source (Rama Prototype)", SOURCE_BONES_RAMA)

target_rig_rama, target_ctrl_rama = create_ik_rig("Rama_TargetIKRig")
setup_ik_rig(target_rig_rama, target_ctrl_rama,
    "/Game/MetaHumans/Gameplay/Mateo/Body/SKM_MH_Rama_BodyMesh", "Target (Rama MetaHuman)", TARGET_BONES_RAMA)

rtg_rama, rtg_ctrl_rama = setup_retargeter(
    "Rama_Retargeter",
    source_rig_rama, target_rig_rama,
    library.load_asset("/Game/Fighters/Rama/Rama/SkeletalMeshes/Rama"),
    library.load_asset("/Game/MetaHumans/Gameplay/Mateo/Body/SKM_MH_Rama_BodyMesh")
)

# ========== RAVANA SETUP ==========
log("\n=== RAVANA SETUP ===")
source_rig_ravana, source_ctrl_ravana = create_ik_rig("Ravana_SourceIKRig")
setup_ik_rig(source_rig_ravana, source_ctrl_ravana,
    "/Game/Fighters/Ravana/Ravana/SkeletalMeshes/Ravana", "Source (Ravana Prototype)", SOURCE_BONES_RAVANA)

target_rig_ravana, target_ctrl_ravana = create_ik_rig("Ravana_TargetIKRig")
setup_ik_rig(target_rig_ravana, target_ctrl_ravana,
    "/Game/MetaHumans/Dominic/Body/SKM_MH_Ravana_BodyMesh", "Target (Ravana MetaHuman)", TARGET_BONES_RAVANA)

rtg_ravana, rtg_ctrl_ravana = setup_retargeter(
    "Ravana_Retargeter",
    source_rig_ravana, target_rig_ravana,
    library.load_asset("/Game/Fighters/Ravana/Ravana/SkeletalMeshes/Ravana"),
    library.load_asset("/Game/MetaHumans/Dominic/Body/SKM_MH_Ravana_BodyMesh")
)

log("\n=== ALL SETUPS COMPLETE ===")
log(f"Rama Source Rig: /Game/MetaHumans/Retargeted/Rama_SourceIKRig")
log(f"Rama Target Rig: /Game/MetaHumans/Retargeted/Rama_TargetIKRig")
log(f"Rama Retargeter: /Game/MetaHumans/Retargeted/Rama_Retargeter")
log(f"Ravana Source Rig: /Game/MetaHumans/Retargeted/Ravana_SourceIKRig")
log(f"Ravana Target Rig: /Game/MetaHumans/Retargeted/Ravana_TargetIKRig")
log(f"Ravana Retargeter: /Game/MetaHumans/Retargeted/Ravana_Retargeter")
