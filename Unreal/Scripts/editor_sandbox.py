"""Exercise native editor automation in a disposable project."""
import json
import os
from pathlib import Path
import unreal as ue

root = "/Game/Phase0Sandbox"
assets = ue.AssetToolsHelpers.get_asset_tools()
lib = ue.EditorAssetLibrary
source = Path(os.environ["DHARMA_AUTOMATION_INPUT"])
objects = {}
for name in ("Rama", "Ravana"):
    task = ue.AssetImportTask()
    task.filename = str(source / (name + ".glb"))
    task.destination_path = root + "/" + name
    task.automated = True
    task.replace_existing = True
    task.save = True
    assets.import_asset_tasks([task])
    imported = task.get_objects()
    meshes = [item for item in imported if isinstance(item, ue.SkeletalMesh)]
    clips = [item for item in imported if isinstance(item, ue.AnimSequence)]
    assert meshes and clips and all(item.get_play_length() > 0 for item in clips), name
    objects[name] = dict(mesh=meshes[0].get_path_name(), clips=len(clips))
floor = ue.AssetImportTask()
floor.filename = str(source / "diff.jpg")
floor.destination_path = root
floor.destination_name = "FloorColor"
floor.automated = floor.replace_existing = floor.save = True
assets.import_asset_tasks([floor])
texture = floor.get_objects()[0]
material = lib.load_asset(root + "/TestMaterial") if lib.does_asset_exist(root + "/TestMaterial") else assets.create_asset(
    "TestMaterial", root, ue.Material, ue.MaterialFactoryNew())
edit = ue.MaterialEditingLibrary
edit.delete_all_material_expressions(material)
sample = edit.create_material_expression(material, ue.MaterialExpressionTextureSample, -250, 0)
sample.set_editor_property("texture", texture)
assert edit.connect_material_property(sample, "RGB", ue.MaterialProperty.MP_BASE_COLOR)
assert lib.save_loaded_asset(material)
levels = ue.get_editor_subsystem(ue.LevelEditorSubsystem)
level = root + "/AutomationLevel"
assert levels.load_level(level) if lib.does_asset_exist(level) else levels.new_level(level)
actors = ue.get_editor_subsystem(ue.EditorActorSubsystem)
for actor_class, pos in ((ue.DirectionalLight, (0, 0, 300)), (ue.CameraActor, (0, -450, 140)),
                         (ue.StaticMeshActor, (0, 0, 0))):
    label = "Phase0 " + actor_class.__name__
    actor = next((item for item in actors.get_all_level_actors() if item.get_actor_label() == label), None)
    if not actor:
        actor = actors.spawn_actor_from_class(actor_class, ue.Vector(*pos), ue.Rotator())
        actor.set_actor_label(label)
    assert actor
    if isinstance(actor, ue.StaticMeshActor):
        component = actor.get_editor_property("static_mesh_component")
        component.set_static_mesh(ue.load_asset("/Engine/BasicShapes/Plane"))
        component.set_material(0, material)
assert levels.save_current_level()
Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_saved_dir()), "phase03.json").write_text(
    json.dumps(dict(fighters=objects, material=material.get_path_name(), level=level), indent=2))
ue.log("DHARMA PHASE 0.3 EDITOR AUTOMATION VERIFIED")
