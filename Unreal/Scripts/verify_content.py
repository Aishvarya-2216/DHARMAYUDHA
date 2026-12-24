"""Read back the cooked-source dependencies in the installed Unreal Editor."""
import unreal as ue

library = ue.EditorAssetLibrary
common = (
    "Cross_Punch", "Crouch_Idle", "Defeat", "Fighting_Idle", "Golf_Putt_Victory",
    "Hook", "Jumping", "Lead_Jab", "Leg_Sweep", "Livershot_Knockdown",
    "Mma_Kick", "Roundhouse_Kick", "Standing_Block_Start", "Standing_Walk_Back",
    "Standing_Walk_Forward", "Surprise_Uppercut",
)
for name, exclusive, attachments in (
    ("Rama", ("Standing_Draw_Arrow",), ("Kodanda_Bow_Visibility", "Kodanda_Arrow_Visibility",
                                       "Kodanda_String_Upper", "Kodanda_String_Lower")),
    ("Ravana", ("Great_Sword_Casting", "Sword_Ready_Preview"), ("Crystal_Sword_Prototype_Visibility",)),
):
    path = f"/Game/Fighters/{name}/{name}/SkeletalMeshes/"
    mesh = library.load_asset(path + name)
    assert isinstance(mesh, ue.SkeletalMesh), path
    skeleton = mesh.get_editor_property("skeleton")
    rig = ue.SkeletalMeshComponent()
    rig.set_skeletal_mesh_asset(mesh)
    bones = [str(rig.get_bone_name(index)) for index in range(rig.get_num_bones())]
    assert len(bones) >= 65, (name, bones)
    for attachment in attachments:
        assert attachment in bones, (name, attachment, bones)
    for suffix in ("LeftFoot", "RightFoot", "LeftToeBase", "RightToeBase"):
        assert any(bone.endswith(suffix) for bone in bones), (name, suffix, bones)
    for clip in common + exclusive:
        sequence = library.load_asset(path + name + clip)
        assert isinstance(sequence, ue.AnimSequence), (name, clip)
        assert sequence.get_play_length() > 0, (name, clip)
        assert sequence.get_editor_property("skeleton") == skeleton, (name, clip)
    ue.log(f"DHARMA VERIFIED {name} {len(bones)} bones {len(common + exclusive)} combat clips; attachments and IK bones present")

for path in (
    "/Game/Lanka/Lanka",
    "/Game/Lanka/Effects/ImpactDust",
    "/Game/Lanka/Materials/Basalt",
    "/Game/Lanka/Materials/Courtyard",
    "/Game/Lanka/Materials/Obsidian",
    "/Game/Lanka/Materials/Gold",
    "/Game/Lanka/Materials/Ember",
    "/Game/Lanka/Materials/Sandstone",
    "/Game/Lanka/Materials/Water",
):
    assert library.load_asset(path), path
ue.log("DHARMA VERIFIED arena dependencies")
