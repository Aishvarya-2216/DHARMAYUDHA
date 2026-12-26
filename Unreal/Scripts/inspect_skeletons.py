"""Inspect source skeleton bones for IK rig creation."""
import unreal as ue

for name in ("Rama", "Ravana"):
    mesh_path = f"/Game/Fighters/{name}/{name}/SkeletalMeshes/{name}"
    mesh = ue.EditorAssetLibrary.load_asset(mesh_path)
    try:
        bone_infos = mesh.get_ref_bone_info_array()
        num_bones = len(bone_infos)
        ue.log(f"DHARMA SKELETON {name}: {num_bones} bones")
        for i in range(num_bones):
            info = bone_infos[i]
            ue.log(f"  BONE {i}: {info.name} parent={info.parent_index}")
    except Exception as e:
        ue.log(f"DHARMA SKELETON {name}: ERROR {e}")
        # Try alternative: get all methods
        methods = [m for m in dir(mesh) if 'bone' in m.lower() or 'skeleton' in m.lower()]
        ue.log(f"  Available methods: {methods}")
