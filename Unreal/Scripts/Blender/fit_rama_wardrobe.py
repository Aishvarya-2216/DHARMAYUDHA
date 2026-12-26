"""Fit Rama's existing dhoti and belt to the exported MetaHuman rest body."""
from math import cos, pi, sin
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[3]
STAGING = ROOT / "Unreal/Build/MetaHumanWearables"
SOURCE = ROOT / "assets/generated/upgraded/Rama_Upgraded.glb"


def world_vertices(mesh):
    return [mesh.matrix_world @ vertex.co for vertex in mesh.data.vertices]


def section(points, height, radius):
    band = [point for point in points if abs(point.z - height) < radius]
    if not band:
        # The exported body has gaps where the default outfit masks the underlying mesh.
        below = max((point.z for point in points if point.z < height), default=None)
        above = min((point.z for point in points if point.z > height), default=None)
        if below is not None and above is not None:
            center_low, span_low = section(points, below, radius)
            center_high, span_high = section(points, above, radius)
            alpha = (height - below) / (above - below)
            return center_low.lerp(center_high, alpha), span_low.lerp(span_high, alpha)
        nearest = below if below is not None else above
        if nearest is None:
            raise RuntimeError(f"No body vertices at height {height:.3f}")
        return section(points, nearest, radius)
    low_x, high_x = min(point.x for point in band), max(point.x for point in band)
    low_y, high_y = min(point.y for point in band), max(point.y for point in band)
    return Vector(((high_x + low_x) / 2, (high_y + low_y) / 2)), Vector(
        ((high_x - low_x) / 2, (high_y - low_y) / 2)
    )


def fit_belt(piece, target_rig, body_points, hem, waist, clearance):
    points = world_vertices(piece)
    lower = Vector(tuple(min(point[axis] for point in points) for axis in range(3)))
    upper = Vector(tuple(max(point[axis] for point in points) for axis in range(3)))
    extent = upper - lower
    sections = [section(body_points, hem + (waist - hem) * row / 8, .065) for row in range(9)]
    world_to_rig = target_rig.matrix_world.inverted()
    piece.parent = target_rig
    piece.matrix_parent_inverse = Matrix.Identity(4)
    piece.matrix_basis = Matrix.Identity(4)
    piece.modifiers.clear()
    piece.vertex_groups.clear()
    pelvis = piece.vertex_groups.new(name="pelvis")
    for vertex, point in zip(piece.data.vertices, points):
        u = max(0.0, min(1.0, (point.z - lower.z) / extent.z))
        row = min(int(u * 8), 7)
        blend = u * 8 - row
        center = sections[row][0].lerp(sections[row + 1][0], blend)
        half_width = sections[row][1].lerp(sections[row + 1][1], blend)
        across = (point.x - lower.x) / extent.x * 2 - 1
        depth = (point.y - lower.y) / extent.y * 2 - 1
        vertex.co = world_to_rig @ Vector((
            center.x + across * (half_width.x + clearance),
            center.y + depth * (half_width.y + clearance),
            hem + (waist - hem) * u,
        ))
        pelvis.add([vertex.index], 1.0, "REPLACE")
    armature = piece.modifiers.new("MetaHuman skin", "ARMATURE")
    armature.object = target_rig
    print(f"DHARMA FIT {piece.name}: {len(points)} verts, {hem:.3f}–{waist:.3f} m")


def drape_dhoti(piece, target_rig, body_points, pelvis):
    material = piece.data.materials[0]
    vertices, faces, weights = [], [], []
    world_to_rig = target_rig.matrix_world.inverted()
    rings, segments = 15, 24
    waist = pelvis + .105
    hem = .15
    for side, sign in (("l", 1), ("r", -1)):
        side_points = [point for point in body_points if 0 <= point.x * sign < .27]
        knee = (target_rig.matrix_world @ target_rig.data.bones[f"calf_{side}"].head_local).z
        start = len(vertices)
        for row in range(rings):
            u = row / (rings - 1)
            height = hem + (waist - hem) * u
            center, body_radius = section(side_points, height, .06)
            fullness = .018 + .045 * sin(pi * u) ** 1.2
            body_radius.x += fullness
            body_radius.y += fullness
            hip = max(0.0, min(1.0, (height - pelvis + .12) / .20))
            shin = (1 - hip) * max(0.0, min(1.0, (knee + .11 - height) / .22))
            for segment in range(segments + 1):
                angle = 2 * pi * segment / segments
                fold = (.008 + .012 * sin(pi * u)) * cos(8 * angle + 4 * u)
                vertices.append(world_to_rig @ Vector((
                    center.x + (body_radius.x + fold) * cos(angle),
                    center.y + (body_radius.y + fold) * sin(angle),
                    height,
                )))
                weights.append({"pelvis": hip, f"thigh_{side}": 1 - hip - shin, f"calf_{side}": shin})
            if row:
                lower = start + (row - 1) * (segments + 1)
                upper = lower + segments + 1
                faces.extend((lower + col, lower + col + 1, upper + col + 1, upper + col)
                             for col in range(segments))
    panel_start = len(vertices)
    panel_columns = 17
    for row in range(rings):
        u = row / (rings - 1)
        height = pelvis - .49 + .58 * u
        center, radius = section(body_points, height, .06)
        for col in range(panel_columns):
            across = col / (panel_columns - 1) * 2 - 1
            x = center.x + across * (.095 + .038 * u)
            y = center.y - radius.y - .05 - .019 * cos(5 * pi * across + u)
            vertices.append(world_to_rig @ Vector((x, y, height - .045 * (1 - u) * (1 - abs(across)))))
            weights.append({"pelvis": .45 + .55 * u, "thigh_l": .275 * (1 - u), "thigh_r": .275 * (1 - u)})
        if row:
            lower = panel_start + (row - 1) * panel_columns
            upper = lower + panel_columns
            faces.extend((lower + col, lower + col + 1, upper + col + 1, upper + col)
                         for col in range(panel_columns - 1))
    mesh = bpy.data.meshes.new("Rama_Dhoti_Drape")
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    mesh.materials.append(material)
    uv = mesh.uv_layers.new(name="FabricUV")
    for face in mesh.polygons:
        face.use_smooth = True
        for loop_index in face.loop_indices:
            index = mesh.loops[loop_index].vertex_index
            if index >= panel_start:
                row, col = divmod(index - panel_start, panel_columns)
                uv.data[loop_index].uv = (col / (panel_columns - 1), row / (rings - 1))
            else:
                row, col = divmod(index % (rings * (segments + 1)), segments + 1)
                uv.data[loop_index].uv = (col / segments, row / (rings - 1))
    piece.vertex_groups.clear()
    piece.data = mesh
    piece.modifiers.clear()
    piece.parent = target_rig
    piece.matrix_parent_inverse = Matrix.Identity(4)
    piece.matrix_basis = Matrix.Identity(4)
    groups = {name: piece.vertex_groups.new(name=name)
              for name in ("pelvis", "thigh_l", "calf_l", "thigh_r", "calf_r")}
    for index, influences in enumerate(weights):
        for name, weight in influences.items():
            if weight > 0:
                groups[name].add([index], weight, "REPLACE")
    piece.modifiers.new("MetaHuman skin", "ARMATURE").object = target_rig
    print(f"DHARMA FIT {piece.name}: {len(vertices)} vertices and {len(faces)} pleated cloth quads")


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=str(STAGING / "Rama_MetaHumanBody.fbx"))
body = next(obj for obj in bpy.context.scene.objects if obj.type == "MESH")
rig = body.find_armature()
assert rig and all(name in rig.data.bones for name in ("pelvis", "thigh_l", "thigh_r"))
body_points = [point for point in world_vertices(body) if abs(point.x) < .27]
pelvis_height = (rig.matrix_world @ rig.data.bones["pelvis"].head_local).z
bpy.ops.import_scene.gltf(filepath=str(SOURCE))

for name in ("Dhoti", "Belt"):
    piece = bpy.data.objects[f"Rama_{name}"]
    piece.name = f"SK_Rama_{name}_Fitted"
    if name == "Dhoti":
        drape_dhoti(piece, rig, body_points, pelvis_height)
    else:
        fit_belt(piece, rig, body_points, pelvis_height + .065, pelvis_height + .13, .039)
    bpy.ops.object.select_all(action="DESELECT")
    piece.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.fbx(filepath=str(STAGING / f"{piece.name}.fbx"), use_selection=True,
                             add_leaf_bones=False, bake_anim=False, object_types={"ARMATURE", "MESH"})
