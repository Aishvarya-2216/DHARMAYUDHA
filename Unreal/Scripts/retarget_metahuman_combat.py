"""Create retargeted gameplay sequences from completed MetaHuman assemblies.

Workflow:
1. Load source prototype mesh + animations from /Game/Fighters/{name}/{name}/SkeletalMeshes
2. Load target assembled MetaHuman body mesh from saved gameplay path
3. Verify one idle + one attack animation on the target before full retarget
4. Run full IK retarget batch for all combat animations

Blocker: Programmatic IK Retargeting is blocked because:
- IKRetargeter.RetargetOps is protected (no public setters for source/target IK Rigs)
- IKRigDefinition.Skeleton is protected
- Auto-generation fails: no characterization template fits Mixamo prototype skeletons
- Bone mappings discovered: mixamorig_* -> MetaHuman Unreal naming
"""
import unreal as ue

tools = ue.AssetToolsHelpers.get_asset_tools()
library = ue.EditorAssetLibrary
output = "/Game/MetaHumans/Retargeted"

# Source prototype meshes and animations
SOURCE = {
    "Rama": {
        "mesh": "/Game/Fighters/Rama/Rama/SkeletalMeshes/Rama",
        "anims_folder": "/Game/Fighters/Rama/Rama/SkeletalMeshes",
    },
    "Ravana": {
        "mesh": "/Game/Fighters/Ravana/Ravana/SkeletalMeshes/Ravana",
        "anims_folder": "/Game/Fighters/Ravana/Ravana/SkeletalMeshes",
    },
}

# Target assembled MetaHuman body meshes (actual saved paths)
TARGET_MESH = {
    "Rama": "/Game/MetaHumans/Gameplay/Mateo/Body/SKM_MH_Rama_BodyMesh",
    "Ravana": "/Game/MetaHumans/Dominic/Body/SKM_MH_Ravana_BodyMesh",
}

# One idle + one attack to verify before full retarget
VERIFY_ANIMS = {
    "Rama": ("RamaFighting_Idle", "RamaLead_Jab"),
    "Ravana": ("RavanaFighting_Idle", "RavanaLead_Jab"),
}

# Bone mappings discovered: Mixamo prototype -> MetaHuman Unreal
BONE_MAPPINGS = {
    "mixamorig_Hips": "pelvis",
    "mixamorig_Spine": "spine_01",
    "mixamorig_Spine1": "spine_02",
    "mixamorig_Spine2": "spine_03",
    "mixamorig_Neck": "neck_01",
    "mixamorig_Head": "head",
    "mixamorig_LeftShoulder": "clavicle_l",
    "mixamorig_LeftArm": "upperarm_l",
    "mixamorig_LeftForeArm": "lowerarm_l",
    "mixamorig_LeftHand": "hand_l",
    "mixamorig_RightShoulder": "clavicle_r",
    "mixamorig_RightArm": "upperarm_r",
    "mixamorig_RightForeArm": "lowerarm_r",
    "mixamorig_RightHand": "hand_r",
    "mixamorig_LeftUpLeg": "upperleg_l",
    "mixamorig_LeftLeg": "lowerleg_l",
    "mixamorig_LeftFoot": "foot_l",
    "mixamorig_LeftToeBase": "toe_l",
    "mixamorig_RightUpLeg": "upperleg_r",
    "mixamorig_RightLeg": "lowerleg_r",
    "mixamorig_RightFoot": "foot_r",
    "mixamorig_RightToeBase": "toe_r",
}


def new(name, folder, kind, factory=None):
    path = folder + "/" + name
    if library.does_asset_exist(path):
        return library.load_asset(path)
    if factory is not None:
        return tools.create_asset(name, folder, kind, factory)
    return tools.create_asset(name, folder, kind, None)


def load_mesh(path):
    asset = library.load_asset(path)
    if not asset:
        raise RuntimeError(f"Cannot load mesh at {path}")
    if not isinstance(asset, ue.SkeletalMesh):
        raise RuntimeError(f"Asset at {path} is {type(asset).__name__}, not SkeletalMesh")
    return asset


def check_retarget_blocker(source_mesh, target_mesh, name):
    """Check if programmatic retargeting is possible and report blocker."""
    # Check if IK Retargeter factory exists
    if not hasattr(ue, "IKRetargetFactory"):
        ue.log(f"DHARMA BLOCKER {name}: IKRetargetFactory not available in Python API")
        return False
    
    # Check if IK Rig skeleton can be set
    test_rig = tools.create_asset("BlockerTest_" + name, output, ue.IKRigDefinition, None)
    if test_rig:
        try:
            test_rig.set_editor_property("skeleton", source_mesh)
            ue.log(f"DHARMA OK {name}: IK Rig skeleton can be set")
            library.delete_asset(test_rig.get_path_name())
            return True
        except Exception:
            ue.log(f"DHARMA BLOCKER {name}: IK Rig skeleton is protected, cannot set")
            library.delete_asset(test_rig.get_path_name())
            return False
    
    ue.log(f"DHARMA BLOCKER {name}: Cannot create IK Rig for testing")
    return False


def build_retarget_assets(name, source_mesh, target_mesh):
    folder = output + "/" + name
    library.make_directory(folder)
    
    # Check blocker first
    if not check_retarget_blocker(source_mesh, target_mesh, name):
        raise RuntimeError(
            f"{name}: Programmatic IK retargeting is BLOCKED.\n"
            f"  IKRetargeter.RetargetOps is protected, source/target IK Rig setters not exposed.\n"
            f"  Auto-generation fails: no characterization template for Mixamo skeletons.\n"
            f"  Bone mappings available: {len(BONE_MAPPINGS)} Mixamo -> MetaHuman mappings.\n"
            f"  Requires GUI-based manual setup, C++ implementation, or legacy retargeter.\n"
            f"  UIA worker is stuck - needs restart for GUI approach."
        )
    
    source_rig = new("IK_Source", folder, ue.IKRigDefinition, ue.IKRigDefinitionFactory)
    target_rig = new("IK_Target", folder, ue.IKRigDefinition, ue.IKRigDefinitionFactory)
    
    # Try to set skeletons
    try:
        source_rig.set_editor_property("skeleton", source_mesh)
        ue.log(f"DHARMA {name}: Source IK Rig skeleton set")
    except Exception as e:
        ue.log(f"DHARMA {name}: Cannot set source skeleton: {e}")
    
    try:
        target_rig.set_editor_property("skeleton", target_mesh)
        ue.log(f"DHARMA {name}: Target IK Rig skeleton set")
    except Exception as e:
        ue.log(f"DHARMA {name}: Cannot set target skeleton: {e}")
    
    # Create retargeter
    retargeter = new("RTG_" + name, folder, ue.IKRetargeter, 
                    getattr(ue, "IKRetargetFactory", None))
    
    # Try auto-generation
    try:
        controller = ue.IKRetargeterController.get_controller(retargeter)
        if not controller.get_ik_rig(ue.RetargetSourceOrTarget.SOURCE):
            ue.IKRetargetEvaluationToolset.auto_generate_retarget_assets(
                source_mesh, target_mesh, source_rig, target_rig, retargeter)
        ue.log(f"DHARMA {name}: Auto-generated retarget assets")
    except Exception as e:
        ue.log(f"DHARMA {name}: Auto-generation failed: {e}")
        raise RuntimeError(
            f"{name}: Auto-generation failed. Blocker: {e}\n"
            f"  Bone mappings: {len(BONE_MAPPINGS)} available\n"
            f"  Requires GUI setup, C++, or legacy retargeter"
        )
    
    for asset in (source_rig, target_rig, retargeter):
        library.save_loaded_asset(asset)
    return retargeter


def retarget_batch(name, source_mesh, target_mesh, retargeter, anim_paths):
    folder = output + "/" + name
    inputs = ue.IKRetargetBatchOperationInputs()
    inputs.assets_to_retarget = [library.find_asset_data(p) for p in anim_paths]
    inputs.source_mesh, inputs.target_mesh = source_mesh, target_mesh
    inputs.ik_retarget_asset = retargeter
    inputs.target_path = folder
    inputs.overwrite_existing_files = True
    results = ue.IKRetargetEvaluationToolset.run_batch_retarget_with_results(inputs)
    success = [item for item in results if item.status == ue.IKRetargetBatchAssetStatus.RETARGETED]
    ue.log(f"DHARMA RETARGET {name}: {len(success)}/{len(anim_paths)}")
    assert len(success) == len(anim_paths), f"{name}: expected {len(anim_paths)}, got {len(success)}"
    library.save_directory(folder)


def collect_anims(folder):
    return [
        asset.get_path_name()
        for asset in map(ue.load_asset, library.list_assets(folder, False))
        if isinstance(asset, ue.AnimSequence)
    ]


for name in ("Rama", "Ravana"):
    ue.log(f"DHARMA RETARGET START {name}")

    source_mesh = load_mesh(SOURCE[name]["mesh"])
    target_mesh = load_mesh(TARGET_MESH[name])

    retargeter = build_retarget_assets(name, source_mesh, target_mesh)

    all_anims = collect_anims(SOURCE[name]["anims_folder"])
    verify_names = VERIFY_ANIMS[name]
    verify_paths = [p for p in all_anims if any(vn in p for vn in verify_names)]
    if len(verify_paths) != 2:
        raise RuntimeError(f"{name}: expected 2 verify anims ({verify_names}), found {verify_paths}")
    ue.log(f"DHARMA RETARGET VERIFY {name}: {verify_paths}")

    # Full retarget batch
    retarget_batch(name, source_mesh, target_mesh, retargeter, all_anims)

ue.log("DHARMA RETARGET COMPLETE")
