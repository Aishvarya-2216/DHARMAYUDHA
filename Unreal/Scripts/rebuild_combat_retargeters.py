"""Build saved combat IK rigs and retarget from the original fighter clips."""
import os

import unreal as ue

LIBRARY = ue.EditorAssetLibrary
ASSET_TOOLS = ue.AssetToolsHelpers.get_asset_tools()
OUTPUT = "/Game/MetaHumans/CombatRetarget"
CHAINS = {
    "Spine": ("Spine", "Spine2", "spine_01", "spine_05"),
    "Neck": ("Neck", "Head", "neck_01", "head"),
    "LeftArm": ("LeftShoulder", "LeftHand", "clavicle_l", "hand_l"),
    "RightArm": ("RightShoulder", "RightHand", "clavicle_r", "hand_r"),
    "LeftLeg": ("LeftUpLeg", "LeftToeBase", "thigh_l", "ball_l"),
    "RightLeg": ("RightUpLeg", "RightToeBase", "thigh_r", "ball_r"),
}


def asset(folder, name, kind, factory):
    path = f"{folder}/{name}"
    if LIBRARY.does_asset_exist(path):
        return LIBRARY.load_asset(path)
    return ASSET_TOOLS.create_asset(name, folder, kind, factory())


def rig(folder, name, mesh, is_source):
    definition = asset(folder, name, ue.IKRigDefinition, ue.IKRigDefinitionFactory)
    controller = ue.IKRigController.get_controller(definition)
    assert controller.set_skeletal_mesh(mesh), mesh.get_path_name()
    existing_chains = {str(chain.chain_name) for chain in controller.get_retarget_chains()}
    for chain, (source_start, source_end, target_start, target_end) in CHAINS.items():
        start, end = (f"mixamorig_{source_start}", f"mixamorig_{source_end}") if is_source else (target_start, target_end)
        if chain in existing_chains:
            controller.remove_retarget_chain(ue.Name(chain))
        assert str(controller.add_retarget_chain(chain, start, end, ue.Name(""))) == chain, (name, chain)
    pelvis = "mixamorig_Hips" if is_source else "pelvis"
    controller.set_retarget_root(pelvis)
    controller.set_root_motion_bone(pelvis if is_source else "root")
    assert LIBRARY.save_loaded_asset(definition, False), name
    return definition


def retarget(name, assembly):
    folder = f"{OUTPUT}/{name}"
    source_folder = f"/Game/Fighters/{name}/{name}/SkeletalMeshes"
    source = ue.load_asset(f"{source_folder}/{name}")
    target = ue.load_asset(f"/Game/MetaHumans/{assembly}/Body/SKM_MH_{name}_BodyMesh")
    assert source and target, name
    source_rig = rig(folder, "IK_Source", source, True)
    target_rig = rig(folder, "IK_Target", target, False)
    retargeter = asset(folder, f"RTG_{name}", ue.IKRetargeter, ue.IKRetargetFactory)
    controller = ue.IKRetargeterController.get_controller(retargeter)
    controller.remove_all_ops()
    controller.set_ik_rig(ue.RetargetSourceOrTarget.SOURCE, source_rig)
    controller.set_ik_rig(ue.RetargetSourceOrTarget.TARGET, target_rig)
    controller.add_default_ops()
    # Combat owns actor travel. Keep pelvis and FK animation, and omit unused IK and root motion.
    for index in reversed(range(controller.get_num_retarget_ops())):
        op = controller.get_op_name(index)
        if str(op) in ("Run IK Rig", "Root Motion"):
            controller.remove_retarget_op(index)
    for chain in CHAINS:
        assert controller.set_source_chain(chain, chain, "FK Chains"), (name, chain)
    assert LIBRARY.save_loaded_asset(retargeter, False), name
    inputs = ue.IKRetargetBatchOperationInputs()
    inputs.source_mesh = source
    inputs.target_mesh = target
    inputs.ik_retarget_asset = retargeter
    inputs.target_path = f"{folder}/Sequences"
    inputs.overwrite_existing_files = True
    assets = [LIBRARY.load_asset(path) for path in LIBRARY.list_assets(source_folder, False)]
    clips = [clip for clip in assets if isinstance(clip, ue.AnimSequence)]
    if os.environ.get("DHARMA_RETARGET_FULL") != "1":
        clips = [clip for clip in clips if clip.get_name() in (f"{name}Fighting_Idle", f"{name}Lead_Jab")]
        assert len(clips) == 2, name
    inputs.assets_to_retarget = [LIBRARY.find_asset_data(clip.get_path_name()) for clip in clips]
    results = ue.IKRetargetEvaluationToolset.run_batch_retarget_with_results(inputs)
    assert len(results) == len(clips) and all(
        result.status == ue.IKRetargetBatchAssetStatus.RETARGETED for result in results
    ), name
    assert LIBRARY.save_directory(inputs.target_path), name
    ue.log(f"DHARMA RETARGET REBUILT {name}: {len(results)} saved clips")


retarget("Rama", "Gameplay/Mateo")
retarget("Ravana", "Dominic")
