"""Run with Blender --background --python-exit-code 1 --python this_file -- INPUT OUTPUT."""
import argparse
import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if path.suffix.lower() == ".fbx":
        bpy.ops.import_scene.fbx(filepath=str(path))
    else:
        bpy.ops.import_scene.gltf(filepath=str(path))


def export(path):
    if path.suffix == ".fbx":
        bpy.ops.export_scene.fbx(filepath=str(path), path_mode="COPY", embed_textures=True,
                                 add_leaf_bones=False, bake_anim_use_all_actions=True)
    else:
        bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_animations=True,
                                  export_animation_mode="ACTIONS")


def inspect():
    scene = bpy.context.scene
    fps = scene.render.fps / scene.render.fps_base
    meshes = []
    for obj in scene.objects:
        if obj.type != "MESH":
            continue
        mesh = obj.data
        mesh.calc_loop_triangles()
        sums = [sum(g.weight for g in v.groups) for v in mesh.vertices]
        meshes.append(dict(name=obj.name, vertices=len(mesh.vertices), triangles=len(mesh.loop_triangles),
                           dimensions=list(obj.dimensions), zero_area=sum(p.area < 1e-12 for p in mesh.polygons),
                           nonfinite=sum(not all(math.isfinite(x) for x in v.co) for v in mesh.vertices),
                           unweighted=sums.count(0), weight_range=[min(sums, default=0), max(sums, default=0)],
                           skin=next((m.object.name for m in obj.modifiers if m.type == "ARMATURE" and m.object), None)))
    return dict(objects=[dict(name=o.name, type=o.type, parent=o.parent.name if o.parent else None,
                              parent_bone=o.parent_bone) for o in scene.objects],
                meshes=meshes,
                skeletons={o.name: {b.name: b.parent.name if b.parent else None for b in o.data.bones}
                           for o in scene.objects if o.type == "ARMATURE"},
                clips=[dict(name=a.name, frames=list(a.frame_range), fps=fps,
                            seconds=(a.frame_range[1]-a.frame_range[0])/fps) for a in bpy.data.actions],
                textures=[dict(name=i.name, size=list(i.size), packed=bool(i.packed_file),
                               missing=not i.has_data and not i.packed_file) for i in bpy.data.images],
                materials={m.name: [{n.name: {s.name: list(s.default_value) if hasattr(s.default_value, "__len__")
                                             else s.default_value for s in n.inputs
                                             if not s.is_linked and s.type in {"VALUE", "RGBA"}}
                                     for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"}
                                    ] if m.node_tree else [] for m in bpy.data.materials})


def optimize(max_texture, ratio):
    if max_texture:
        for img in bpy.data.images:
            if max(img.size) > max_texture:
                scale = max_texture / max(img.size)
                img.scale(*(max(1, round(size * scale)) for size in img.size))
                img.pack()
    if ratio < 1:
        for obj in bpy.context.scene.objects:
            if obj.type == "MESH" and any(m.type == "ARMATURE" for m in obj.modifiers):
                bpy.context.view_layer.objects.active = obj
                modifier = obj.modifiers.new("Experimental LOD", "DECIMATE")
                modifier.ratio = ratio
                bpy.ops.object.modifier_apply(modifier=modifier.name)


def render(output):
    scene = bpy.context.scene
    body = max((o for o in scene.objects if o.type == "MESH" and o.find_armature()), key=lambda o: len(o.data.vertices))
    points = [body.matrix_world @ Vector(v) for v in body.bound_box]
    center = sum(points, Vector()) / 8
    height = max(v.z for v in points) - min(v.z for v in points)
    rig = body.find_armature()
    is_rama = any(o.name == "Kodanda_Bow_Visibility" for o in scene.objects)
    pose_name = "Standing Draw Arrow" if is_rama else "Sword Ready Preview"
    draw = bpy.data.actions.get(pose_name)
    if draw:
        rig.animation_data_create()
        rig.animation_data.action = draw
        scene.frame_set(int(draw.frame_range[0] + (draw.frame_range[1] - draw.frame_range[0]) * .65))
    weapon = scene.objects.get("Kodanda_Bow_Visibility" if is_rama else "Crystal_Sword_Prototype_Visibility")
    weapon_points = []
    if weapon:
        # Expose the attachment on this inspection copy. Export occurs before this override.
        weapon.animation_data_clear()
        weapon.scale = (1, 1, 1)
        bpy.context.view_layer.update()
        weapon_points = [o.matrix_world @ Vector(v) for o in weapon.children_recursive
                         if o.type == "MESH" and o.matrix_world.to_scale().length > .001
                         for v in o.bound_box]
    camera = bpy.data.objects.new("Audit camera", bpy.data.cameras.new("Audit camera"))
    scene.collection.objects.link(camera)
    scene.camera = camera
    camera.data.type = "ORTHO"
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.color_type = "TEXTURE"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x = scene.render.resolution_y = 768
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    for label, direction, lift, scale in [
        ("front", (0,-1,0), 0, 1.4), ("side",(1,0,0),0,1.4), ("rear",(0,1,0),0,1.4),
        ("face",(0,-1,.06),.39,.34), ("combat",(1,-2,.24),0,1.55), ("weapon",(1,-2,.08),.12,.83)
    ]:
        aim = center + Vector((0, 0, height * lift))
        if label == "weapon" and weapon_points:
            lo = Vector(tuple(min(p[i] for p in weapon_points) for i in range(3)))
            hi = Vector(tuple(max(p[i] for p in weapon_points) for i in range(3)))
            aim = (lo + hi) / 2
            scale = max((hi - lo).length * 1.16 / height, .34)
        camera.location = aim + Vector(direction).normalized() * height * 3
        camera.rotation_euler = (aim-camera.location).to_track_quat("-Z","Y").to_euler()
        camera.data.ortho_scale = height * scale
        scene.render.filepath = str(output / (label + ".png"))
        bpy.ops.render.render(write_still=True)


def main():
    cli = argparse.ArgumentParser()
    cli.add_argument("source", type=Path)
    cli.add_argument("output", type=Path)
    cli.add_argument("--texture-limit", type=int, default=0)
    cli.add_argument("--lod-ratio", type=float, default=1)
    cli.add_argument("--roughness", type=float)
    cli.add_argument("--render", action="store_true")
    cli.add_argument("--export", choices=("glb", "fbx"), action="append", default=[])
    args = cli.parse_args(sys.argv[sys.argv.index("--")+1:])
    args.output.mkdir(parents=True, exist_ok=True)
    load(args.source.resolve())
    baseline = inspect()
    (args.output / "source.json").write_text(json.dumps(baseline, indent=2))
    if args.roughness is not None:
        for material in bpy.data.materials:
            for shader in material.node_tree.nodes if material.node_tree else []:
                if shader.type == "BSDF_PRINCIPLED" and not shader.inputs["Roughness"].is_linked:
                    shader.inputs["Roughness"].default_value = args.roughness
    optimize(args.texture_limit, args.lod_ratio)
    for fmt in args.export:
        export((args.output / ("roundtrip." + fmt)).resolve())
    if args.render:
        render(args.output.resolve())
    for fmt in args.export:
        load((args.output / ("roundtrip." + fmt)).resolve())
        result = inspect()
        (args.output / ("roundtrip-" + fmt + ".json")).write_text(json.dumps(result, indent=2))
        assert result["skeletons"] and result["clips"] and result["textures"], fmt


if __name__ == "__main__":
    main()
