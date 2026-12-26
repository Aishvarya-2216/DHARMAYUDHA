"""Compare skeleton bone names between prototypes and MetaHumans."""
import unreal as ue

for name in ("Rama", "Ravana"):
    # Source prototype skeleton
    proto_mesh = ue.EditorAssetLibrary.load_asset(f"/Game/Fighters/{name}/{name}/SkeletalMeshes/{name}")
    proto_skel = proto_mesh.skeleton
    proto_ref = proto_skel.get_reference_pose()
    proto_bones = [proto_ref.get_bone_name(i) for i in range(proto_ref.get_num_transforms())]
    
    # Target MetaHuman skeleton
    target_path = f"/Game/MetaHumans/Gameplay/Mateo/Body/SKM_MH_Rama_BodyMesh" if name == "Rama" else f"/Game/MetaHumans/Dominic/Body/SKM_MH_Ravana_BodyMesh"
    target_mesh = ue.EditorAssetLibrary.load_asset(target_path)
    target_skel = target_mesh.skeleton
    target_ref = target_skel.get_reference_pose()
    target_bones = [target_ref.get_bone_name(i) for i in range(target_ref.get_num_transforms())]
    
    ue.log(f"DHARMA SKEL {name}: prototype={len(proto_bones)} bones, metaHuman={len(target_bones)} bones")
    
    # Find matching bone names
    proto_set = set(proto_bones)
    target_set = set(target_bones)
    common = proto_set & target_set
    ue.log(f"DHARMA SKEL {name}: common bones={len(common)}")
    
    # List prototype bones not in target
    missing_from_target = proto_set - target_set
    ue.log(f"DHARMA SKEL {name}: proto-only={len(missing_from_target)}: {sorted(missing_from_target)[:10]}")
    
    # List target bones not in prototype
    missing_from_proto = target_set - proto_set
    ue.log(f"DHARMA SKEL {name}: target-only={len(missing_from_proto)}: {sorted(missing_from_proto)[:10]}")
    
    ue.log(f"DHARMA SKEL {name}: Common bone names: {sorted(common)[:20]}")

ue.log("DHARMA SKEL COMPARE COMPLETE")
