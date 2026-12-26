"""Export existing outfits and weapon attachments on their source rigs for fitting."""
import json
from pathlib import Path

import bpy

ROOT = Path(__file__).resolve().parents[3]
OUTPUT = ROOT / "Unreal/Build/MetaHumanWearables"
BODY = {"Rama": "Rama_Textured", "Ravana": "Ravana_Textured"}


def prepare(fighter):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    source = ROOT / "assets/generated/upgraded" / f"{fighter}_Upgraded.glb"
    bpy.ops.import_scene.gltf(filepath=str(source))
    scene = bpy.context.scene
    body = scene.objects[BODY[fighter]]
    meshes = [obj for obj in scene.objects if obj.type == "MESH" and obj != body
              and not obj.name.startswith("Icosphere")]
    selected = set(meshes)
    for obj in meshes:
        parent = obj.parent
        while parent:
            selected.add(parent)
            parent = parent.parent
        armature = obj.find_armature()
        if armature:
            selected.add(armature)
    for obj in scene.objects:
        obj.select_set(obj in selected)
    names = sorted(obj.name for obj in meshes)
    path = OUTPUT / f"{fighter}_Wearables.glb"
    bpy.ops.export_scene.gltf(filepath=str(path), use_selection=True, export_format="GLB",
                              export_animations=False)
    if fighter == "Ravana":
        # LOD2 candidate keeps weapons and hand attachments at source resolution.
        for obj in meshes:
            if not obj.name.startswith(("Ravana_ChestPlate", "Ravana_TenHead_", "Ravana_Crown")):
                continue
            bpy.context.view_layer.objects.active = obj
            modifier = obj.modifiers.new("Wearables LOD2", "DECIMATE")
            modifier.ratio = .48
            bpy.ops.object.modifier_apply(modifier=modifier.name)
        bpy.ops.export_scene.gltf(filepath=str(OUTPUT / "Ravana_Wearables_LOD2.glb"),
                                  use_selection=True, export_format="GLB", export_animations=False)
    return names


OUTPUT.mkdir(parents=True, exist_ok=True)
(OUTPUT / "wearables.json").write_text(json.dumps({name: prepare(name) for name in BODY}, indent=2))
