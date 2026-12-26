"""Import fitted garments against the existing Rama MetaHuman skeleton."""
from pathlib import Path

import unreal as ue

library = ue.EditorAssetLibrary
body = ue.load_asset("/Game/MetaHumans/Gameplay/Mateo/Body/SKM_MH_Rama_BodyMesh")
skeleton = body.get_editor_property("skeleton")
destination = "/Game/MetaHumans/FittedWardrobe/Rama"
staging = Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir())) / "Build/MetaHumanWearables"

for piece in ("Dhoti", "Belt"):
    name = f"SK_Rama_{piece}_Fitted"
    source = staging / f"{name}.fbx"
    assert source.is_file(), source
    options = ue.FbxImportUI()
    options.set_editor_property("automated_import_should_detect_type", False)
    options.set_editor_property("mesh_type_to_import", ue.FBXImportType.FBXIT_SKELETAL_MESH)
    options.set_editor_property("import_as_skeletal", True)
    options.set_editor_property("import_mesh", True)
    options.set_editor_property("skeleton", skeleton)
    options.set_editor_property("import_materials", False)
    options.set_editor_property("import_textures", False)
    options.set_editor_property("create_physics_asset", False)
    task = ue.AssetImportTask()
    task.set_editor_property("filename", str(source))
    task.set_editor_property("destination_path", destination)
    task.set_editor_property("automated", True)
    task.set_editor_property("replace_existing", True)
    task.set_editor_property("save", False)
    task.set_editor_property("factory", ue.FbxFactory())
    task.set_editor_property("options", options)
    ue.AssetToolsHelpers.get_asset_tools().import_asset_tasks([task])
    mesh = library.load_asset(f"{destination}/{name}")
    assert isinstance(mesh, ue.SkeletalMesh) and mesh.get_editor_property("skeleton") == skeleton, name
    candidate = ue.load_asset(
        f"/Game/MetaHumans/WardrobeCandidates/Rama_Wearables/Rama_Wearables/SkeletalMeshes/Rama_{piece}"
    )
    materials = list(mesh.get_editor_property("materials"))
    candidate_materials = candidate.get_editor_property("materials")
    assert len(materials) == len(candidate_materials) == 1, name
    materials[0].set_editor_property("material_interface", candidate_materials[0].get_editor_property("material_interface"))
    mesh.set_editor_property("materials", materials)
    assert library.save_loaded_asset(mesh, False), name
    ue.log(f"DHARMA FITTED WARDROBE {mesh.get_path_name()} {skeleton.get_path_name()}")
