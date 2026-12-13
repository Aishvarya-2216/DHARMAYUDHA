#!/usr/bin/env python3
"""Generate one DHARMAYUDHA character with MPFB2 in headless Blender.

Usage:
  blender --background --python tools/character_pipeline/generate_character.py -- \
      --id rama --root C:/path/to/dharmayudha

Pipeline: MPFB create_human (macro phenotype from characters.json) ->
builtin "game_engine" rig -> skin (.mhmat) -> clothes/hair/equipment (.mhclo)
-> optional tint multiply on skin material -> optional custom extras
(Ravana ten-head crown) -> weapon attached to hand bone group ->
auto-calibrated baked actions (idle/walk/run/punches/kicks/guard/crouch/
hit/air/dash/throw/surge/ult/victory/defeat) -> decimate if >70k tris ->
save .blend (packed) -> export GLB -> sidecar JSON (yaw offset for Godot,
measured height/triangles, assets used/missing, action list).

Auto-calibration: for each limb rotation we try +angle, measure the child
joint displacement in world space, and keep the sign that moves it toward
the desired direction (character forward / up / back). No visual guessing.
"""
import argparse, json, math, os, sys
import bpy
from mathutils import Vector

REPORT = {"assets_used": [], "assets_missing": [], "warnings": [], "actions": []}
ARM = None
CALIB = {}  # (bone, axis, desired) -> signed angle per unit


def log(*a):
    print("[GEN]", *a, flush=True)


def enable_mpfb():
    for mod in ("bl_ext.blender_org.mpfb", "mpfb"):
        try:
            bpy.ops.preferences.addon_enable(module=mod)
            log("enabled", mod)
            return True
        except Exception as e:
            log("addon_enable failed", mod, e)
    return False


def user_data_roots():
    import bl_ext.blender_org.mpfb as pkg
    from bl_ext.blender_org.mpfb.services.locationservice import LocationService
    roots = []
    for getter in ("get_user_data", "get_mh_user_data"):
        try:
            p = getattr(LocationService, getter)()
            if p and os.path.isdir(p):
                roots.append(p)
        except Exception:
            pass
    try:
        roots.append(LocationService.get_mpfb_data())
    except Exception:
        pass
    log("asset roots:", roots)
    return roots


def find_asset(roots, subdir, needle, ext):
    needle = needle.lower()
    for root in roots:
        base = os.path.join(root, subdir)
        if not os.path.isdir(base):
            continue
        for dirpath, _dirs, files in os.walk(base):
            for f in files:
                low = f.lower()
                if low.endswith(ext) and needle in low:
                    return os.path.join(dirpath, f)
    return None


def find_by_keywords(roots, subdir, keywords, ext, max_n=2):
    out = []
    for kw in keywords:
        p = find_asset(roots, subdir, kw, ext)
        if p and p not in out:
            out.append(p)
        if len(out) >= max_n:
            break
    return out


def eval_bone_head(arm, name):
    dg = bpy.context.evaluated_depsgraph_get()
    ev = arm.evaluated_get(dg)
    return (ev.matrix_world @ ev.pose.bones[name].head).copy()


def rotate_bone(arm, name, axis, angle):
    pb = arm.pose.bones[name]
    pb.rotation_mode = 'XYZ'
    e = list(pb.rotation_euler)
    e[axis] += angle
    pb.rotation_euler = e


def reset_pose(arm):
    for pb in arm.pose.bones:
        pb.rotation_euler = (0.0, 0.0, 0.0)
        pb.location = (0.0, 0.0, 0.0)
    bpy.context.view_layer.update()


def facing_and_up(arm):
    fl = (eval_bone_head(arm, "ball_l") + eval_bone_head(arm, "ball_r")) * 0.5
    ft = (eval_bone_head(arm, "foot_l") + eval_bone_head(arm, "foot_r")) * 0.5
    fwd = fl - ft
    fwd.z = 0.0
    if fwd.length < 1e-6:
        fwd = Vector((0, -1, 0))  # Blender characters face -Y by default convention fallback
    return fwd.normalized(), Vector((0, 0, 1))


CHILD = {"upperarm_r": "lowerarm_r", "upperarm_l": "lowerarm_l", "lowerarm_r": "hand_r",
         "lowerarm_l": "hand_l", "thigh_r": "calf_r", "thigh_l": "calf_l",
         "calf_r": "foot_r", "calf_l": "foot_l", "spine_02": "spine_03", "spine_03": "head",
         "neck_01": "head"}


def calib_rotate(arm, bone, axis, desired_vec, angle=1.2):
    """Rotate bone around local axis by +/-angle; keep sign moving child toward desired_vec."""
    child = CHILD.get(bone, bone)
    reset_ok = None
    base = eval_bone_head(arm, child)
    rotate_bone(arm, bone, axis, angle)
    bpy.context.view_layer.update()
    moved = eval_bone_head(arm, child) - base
    sign = 1.0
    if moved.dot(desired_vec) < 0:
        rotate_bone(arm, bone, axis, -2.0 * angle)
        sign = -1.0
        bpy.context.view_layer.update()
        moved2 = eval_bone_head(arm, child) - base
        if moved2.dot(desired_vec) < 0:
            rotate_bone(arm, bone, axis, angle)  # undo to 0-ish (best effort)
    return sign * angle


def apply_calibrated(arm, spec_poses, fwd, up):
    """spec_poses: list of (bone, axis, desired_name, amount_fraction_of_1.2rad)"""
    dirs = {"fwd": fwd, "back": -fwd, "up": up, "down": -up}
    for bone, axis, dname, amt in spec_poses:
        calib_rotate(arm, bone, axis, dirs[dname], 1.2 * amt)


def move_pelvis(arm, fwd, up, down_m=0.4):
    base = eval_bone_head(arm, "pelvis")
    pb = arm.pose.bones["pelvis"]
    pb.location.z += 1.0
    bpy.context.view_layer.update()
    disp = eval_bone_head(arm, "pelvis") - base
    pb.location.z -= 1.0
    bpy.context.view_layer.update()
    if disp.length < 1e-6:
        return
    # scale local z so world displacement ~ -down_m along up
    per_unit_up = disp.dot(up)
    if abs(per_unit_up) < 1e-6:
        return
    pb.location.z += (-down_m) / per_unit_up


def keyframe_all(arm, frame):
    for pb in arm.pose.bones:
        pb.keyframe_insert("rotation_euler", frame=frame)
        pb.keyframe_insert("location", frame=frame)


def bake(arm, name, keys):
    """keys: list of (frame, callable(arm)->None applied after reset)"""
    if arm.animation_data is None:
        arm.animation_data_create()
    act = bpy.data.actions.new(name)
    arm.animation_data.action = act
    for frame, fn in keys:
        bpy.context.scene.frame_set(frame)
        reset_pose(arm)
        fn(arm)
        bpy.context.view_layer.update()
        keyframe_all(arm, frame)
    REPORT["actions"].append(name)
    log("baked action", name, "keys", len(keys))


def pore():
    return None


def make_actions(arm):
    fwd, up = facing_and_up(arm)
    log("facing(world)=", tuple(round(v, 3) for v in fwd))
    REPORT["facing_blender"] = [fwd.x, fwd.y, fwd.z]

    def P(spec):
        return lambda a: apply_calibrated(a, spec, fwd, up)

    # idle: subtle sway, arms slightly forward
    bake(arm, "idle", [
        (1, P([("upperarm_r", 0, "fwd", 0.06), ("upperarm_l", 0, "fwd", 0.06), ("spine_02", 0, "back", 0.02)])),
        (24, P([("upperarm_r", 0, "fwd", 0.10), ("upperarm_l", 0, "fwd", 0.10), ("spine_02", 0, "back", 0.05)])),
        (48, P([("upperarm_r", 0, "fwd", 0.06), ("upperarm_l", 0, "fwd", 0.06), ("spine_02", 0, "back", 0.02)])),
    ])
    # walk / run cycles
    for nm, amp, thigh_amp in (("walk", 0.45, 0.5), ("run", 0.8, 0.95)):
        def legswap(a, amp=amp, thigh_amp=thigh_amp, phase=0):
            if phase == 0:
                apply_calibrated(a, [("thigh_r", 0, "fwd", thigh_amp), ("thigh_l", 0, "back", thigh_amp * 0.8),
                                     ("calf_l", 0, "back", amp), ("upperarm_l", 0, "fwd", amp), ("upperarm_r", 0, "back", amp),
                                     ("spine_02", 0, "fwd", 0.12)], fwd, up)
            else:
                apply_calibrated(a, [("thigh_l", 0, "fwd", thigh_amp), ("thigh_r", 0, "back", thigh_amp * 0.8),
                                     ("calf_r", 0, "back", amp), ("upperarm_r", 0, "fwd", amp), ("upperarm_l", 0, "back", amp),
                                     ("spine_02", 0, "fwd", 0.12)], fwd, up)
        bake(arm, nm, [(1, lambda a: legswap(a, phase=0)), (12, lambda a: legswap(a, phase=1)),
                       (24, lambda a: legswap(a, phase=0))])
    # punches
    for nm, arm_b, elb_b, other in (("punch_r", "upperarm_r", "lowerarm_r", "upperarm_l"),
                                   ("punch_l", "upperarm_l", "lowerarm_l", "upperarm_r")):
        bake(arm, nm, [
            (1, P([(arm_b, 0, "fwd", 0.75), (other, 0, "fwd", 0.75)])),
            (6, P([(arm_b, 0, "fwd", 1.25), (elb_b, 0, "fwd", 0.35), (other, 0, "fwd", 0.6), ("spine_02", 0, "fwd", 0.15)])),
            (10, P([(arm_b, 0, "fwd", 1.25), (elb_b, 0, "fwd", 0.35), (other, 0, "fwd", 0.6), ("spine_02", 0, "fwd", 0.15)])),
            (18, P([(arm_b, 0, "fwd", 0.75), (other, 0, "fwd", 0.75)])),
        ])
    # kicks
    for nm, th, cf, arm_b in (("kick_r", "thigh_r", "calf_r", "upperarm_l"),
                              ("kick_l", "thigh_l", "calf_l", "upperarm_r")):
        bake(arm, nm, [
            (1, P([(th, 0, "fwd", 0.4)])),
            (8, P([(th, 0, "fwd", 1.0), (cf, 0, "back", 1.15), (arm_b, 0, "back", 0.4)])),
            (12, P([(th, 0, "fwd", 1.05), (cf, 0, "fwd", 0.15), (arm_b, 0, "back", 0.5)])),
            (24, P([(th, 0, "fwd", 0.2)])),
        ])
    # guard / crouch / hit / air / dash / throw / surge / ult / victory / defeat
    bake(arm, "guard", [(1, P([("upperarm_r", 0, "fwd", 0.95), ("upperarm_l", 0, "fwd", 0.95),
                               ("lowerarm_r", 0, "up", 0.8), ("lowerarm_l", 0, "up", 0.8), ("spine_02", 0, "fwd", 0.1)]))])
    bake(arm, "crouch", [(1, lambda a: (move_pelvis(a, fwd, up, 0.38),
                                        apply_calibrated(a, [("thigh_r", 0, "fwd", 0.9), ("thigh_l", 0, "fwd", 0.9),
                                                             ("calf_r", 0, "back", 1.1), ("calf_l", 0, "back", 1.1),
                                                             ("spine_02", 0, "fwd", 0.35)], fwd, up)))])
    bake(arm, "hit", [(1, P([("spine_03", 0, "back", 0.4), ("head", 0, "back", 0.3)])),
                      (12, P([("spine_03", 0, "back", 0.1)]))])
    bake(arm, "air", [(1, P([("thigh_r", 0, "fwd", 0.6), ("calf_r", 0, "back", 1.0),
                             ("thigh_l", 0, "fwd", 0.3), ("upperarm_r", 2, "up", 0.8), ("upperarm_l", 2, "up", 0.8)]))])
    bake(arm, "dash", [(1, P([("spine_02", 0, "fwd", 0.45), ("thigh_r", 0, "back", 0.7), ("thigh_l", 0, "fwd", 0.6),
                              ("upperarm_r", 0, "back", 0.7), ("upperarm_l", 0, "back", 0.7)])),
                       (16, P([("spine_02", 0, "fwd", 0.45), ("thigh_r", 0, "back", 0.7), ("thigh_l", 0, "fwd", 0.6),
                                ("upperarm_r", 0, "back", 0.7), ("upperarm_l", 0, "back", 0.7)]))])
    bake(arm, "throw", [(1, P([("upperarm_r", 0, "fwd", 0.8), ("upperarm_l", 0, "fwd", 0.8)])),
                        (8, P([("upperarm_r", 0, "fwd", 0.95), ("upperarm_l", 0, "fwd", 0.95), ("spine_02", 0, "fwd", 0.3)])),
                        (20, P([("upperarm_r", 0, "fwd", 0.5), ("upperarm_l", 0, "fwd", 0.5)]))])
    bake(arm, "surge", [(1, P([("upperarm_r", 2, "up", 1.6), ("upperarm_l", 2, "up", 1.6), ("head", 0, "back", 0.25)])),
                        (24, P([("upperarm_r", 2, "up", 1.9), ("upperarm_l", 2, "up", 1.9), ("head", 0, "back", 0.3)]))])
    bake(arm, "ult", [(1, P([("upperarm_r", 2, "up", 2.0), ("upperarm_l", 2, "up", 2.0), ("spine_03", 0, "back", 0.25)])),
                      (24, P([("upperarm_r", 2, "up", 2.3), ("upperarm_l", 2, "up", 2.3), ("spine_03", 0, "back", 0.35)]))])
    bake(arm, "victory", [(1, P([("upperarm_r", 2, "up", 2.2), ("upperarm_l", 2, "up", 1.2)])),
                          (18, P([("upperarm_r", 2, "up", 2.4), ("upperarm_l", 2, "up", 1.5)])),
                          (36, P([("upperarm_r", 2, "up", 2.2), ("upperarm_l", 2, "up", 1.2)]))])
    bake(arm, "defeat", [(1, P([("spine_02", 0, "back", 0.2)])),
                         (30, lambda a: (move_pelvis(a, fwd, up, 0.5),
                                         apply_calibrated(a, [("spine_02", 0, "fwd", 0.7), ("head", 0, "fwd", 0.5),
                                                              ("thigh_r", 0, "fwd", 0.8), ("calf_r", 0, "back", 1.2),
                                                              ("thigh_l", 0, "fwd", 0.8), ("calf_l", 0, "back", 1.2)], fwd, up)))])
    return fwd


def tint_material(mat, rgb):
    if mat is None or not mat.use_nodes:
        return False
    for node in mat.node_tree.nodes:
        if node.type == 'BSDF_PRINCIPLED' and node.inputs.get("Base Color"):
            inp = node.inputs["Base Color"]
            if inp.links:
                mix = mat.node_tree.nodes.new('ShaderNodeMix')
                mix.data_type = 'RGBA'
                mix.blend_type = 'MULTIPLY'
                mix.inputs[0].default_value = 1.0  # Factor_Float (probed sockets on Blender 5.3)
                mix.inputs[7].default_value = (*rgb, 1.0)  # B_Color = tint
                mat.node_tree.links.new(inp.links[0].from_socket, mix.inputs[6])  # A_Color = texture
                mat.node_tree.links.new(mix.outputs[2], inp)  # Result_Color -> Base Color
                return True
            inp.default_value = (*rgb, 1.0)
            return True
    return False


def apply_tint_to_object(obj, rgb, label):
    done = 0
    for slot in obj.data.materials:
        if slot and tint_material(slot, rgb):
            done += 1
            log("tint applied", label, slot.name, rgb)
    return done


def make_material(name, color, metallic=0.0, roughness=0.45):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    return m


def bind_to_bone(obj, arm, bone):
    if obj.type != 'MESH':
        return
    vg = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
    vg.add(list(range(len(obj.data.vertices))), 1.0, 'REPLACE')
    mod = obj.modifiers.new("Armature", 'ARMATURE')
    try:
        mod.object = arm  # Blender 5.x property name
    except Exception:
        mod.target = arm
    obj.parent = arm


def build_ten_head_crown(arm, fwd, up):
    bpy.ops.object.select_all(action='DESELECT')
    head_pos = eval_bone_head(arm, "head")
    objs = []
    gold = make_material("CrownGold", (0.85, 0.62, 0.18), metallic=1.0, roughness=0.32)
    dark = make_material("CrownDark", (0.10, 0.08, 0.10), metallic=0.4, roughness=0.5)
    side = fwd.cross(up).normalized()
    for i in range(10):
        t = (i - 4.5) / 4.5  # -1..1 arc
        bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.085)
        headlet = bpy.context.active_object
        headlet.name = f"CrownHead{i}"
        ang = t * 0.95
        pos = head_pos + up * (0.30 + 0.10 * (1 - t * t)) + side * (t * 0.26) + fwd * (0.05 * (1 - abs(t)))
        headlet.location = pos
        headlet.scale = (1.0, 1.18, 1.05)
        bpy.ops.object.transform_apply(scale=True)
        bpy.ops.mesh.primitive_cone_add(vertices=10, radius1=0.05, radius2=0.0, depth=0.12)
        crown = bpy.context.active_object
        crown.name = f"CrownTip{i}"
        crown.location = pos + up * 0.13
        for o, m in ((headlet, dark), (crown, gold)):
            o.data.materials.append(m)
            objs.append(o)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    joined = bpy.context.active_object
    joined.name = "TenHeadCrown"
    bind_to_bone(joined, arm, "head")
    log("ten-head crown built at", tuple(round(v, 2) for v in head_pos))
    REPORT["assets_used"].append("custom:TenHeadCrown(10 gold/dark headlets)")


def build_fallback_weapon(kind, arm, bone, fwd, up):
    bpy.ops.object.select_all(action='DESELECT')
    hand = eval_bone_head(arm, bone)
    objs = []
    if kind == "bow":
        curve = bpy.data.curves.new("BowCurve", 'CURVE')
        curve.dimensions = '3D'
        curve.bevel_depth = 0.016
        curve.bevel_resolution = 3
        spline = curve.splines.new('BEZIER')
        pts = [(-0.62, 0, -0.18), (-0.30, 0, 0.10), (0.0, 0, 0.16), (0.30, 0, 0.10), (0.62, 0, -0.18)]
        spline.bezier_points.add(len(pts) - 1)
        for bp, co in zip(spline.bezier_points, pts):
            bp.co = co
            bp.handle_left_type = bp.handle_right_type = 'AUTO'
        obj = bpy.data.objects.new("DivineBow", curve)
        bpy.context.collection.objects.link(obj)
        obj.location = hand + fwd * 0.18 + up * 0.05
        obj.rotation_euler = (0, 0, math.radians(90))
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.convert(target='MESH')
        obj.data.materials.append(make_material("BowWoodGold", (0.45, 0.28, 0.08), metallic=0.55, roughness=0.4))
        objs.append(obj)
    else:  # sword / spear / axe / mace fallbacks (joined into one mesh)
        steel = make_material("BladeSteel", (0.75, 0.78, 0.82), metallic=1.0, roughness=0.25)
        gold = make_material("GuardGold", (0.85, 0.62, 0.18), metallic=1.0, roughness=0.3)
        wood = make_material("ShaftWood", (0.35, 0.22, 0.10), roughness=0.75)
        parts = []
        if kind == "sword":
            bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.045, radius2=0.0, depth=0.85)
            blade = bpy.context.active_object; blade.name = "SwordBlade"
            blade.scale = (1.0, 0.35, 1.0); bpy.ops.object.transform_apply(scale=True)
            blade.data.materials.append(steel); parts.append(blade)
            bpy.ops.mesh.primitive_cube_add(size=0.16)
            guard = bpy.context.active_object; guard.name = "SwordGuard"
            guard.scale = (1.4, 0.35, 0.35); bpy.ops.object.transform_apply(scale=True)
            guard.data.materials.append(gold); parts.append(guard)
            bpy.ops.mesh.primitive_cylinder_add(radius=0.022, depth=0.18)
            grip = bpy.context.active_object; grip.name = "SwordGrip"
            grip.data.materials.append(make_material("GripDark", (0.12, 0.08, 0.06), roughness=0.8)); parts.append(grip)
            joined_name, rot = "ChandraharaSword", (math.radians(95), 0, 0)
        elif kind == "spear":
            bpy.ops.mesh.primitive_cylinder_add(radius=0.025, depth=1.7)
            shaft = bpy.context.active_object; shaft.name = "SpearShaft"
            shaft.data.materials.append(wood); parts.append(shaft)
            bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=0.05, radius2=0.0, depth=0.38)
            tip = bpy.context.active_object; tip.name = "SpearTip"; tip.location.z = 1.02
            tip.data.materials.append(steel); parts.append(tip)
            joined_name, rot = "Spear", (math.radians(90), 0, 0)
        elif kind == "axe":
            bpy.ops.mesh.primitive_cylinder_add(radius=0.03, depth=1.05)
            shaft = bpy.context.active_object; shaft.name = "AxeShaft"
            shaft.data.materials.append(wood); parts.append(shaft)
            bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.30, radius2=0.05, depth=0.12)
            head = bpy.context.active_object; head.name = "AxeHead"
            head.location = (0.22, 0, 0.42); head.rotation_euler = (0, math.radians(90), 0)
            head.scale = (1.0, 1.0, 0.35); bpy.ops.object.transform_apply(scale=True)
            head.data.materials.append(steel); parts.append(head)
            joined_name, rot = "ParashuAxe", (math.radians(90), 0, 0)
        else:  # mace / gada / club
            bpy.ops.mesh.primitive_cylinder_add(radius=0.028, depth=0.55)
            shaft = bpy.context.active_object; shaft.name = "MaceShaft"
            shaft.data.materials.append(wood); parts.append(shaft)
            bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.11)
            head = bpy.context.active_object; head.name = "MaceHead"; head.location.z = 0.36
            head.data.materials.append(gold); parts.append(head)
            for i in range(6):
                a = i * math.pi / 3.0
                bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.03, radius2=0.0, depth=0.09)
                spike = bpy.context.active_object; spike.name = f"MaceSpike{i}"
                spike.location = (math.cos(a) * 0.13, math.sin(a) * 0.13, 0.36)
                spike.rotation_euler = (math.radians(90), 0, -a)
                spike.data.materials.append(steel); parts.append(spike)
            joined_name, rot = "GadaMace", (math.radians(95), 0, 0)
        bpy.ops.object.select_all(action='DESELECT')
        for o in parts:
            o.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        bpy.ops.object.join()
        joined = bpy.context.active_object
        joined.name = joined_name
        joined.location = hand + fwd * 0.22
        joined.rotation_euler = rot
        objs = [joined]
    for o in objs:
        bind_to_bone(o, arm, "hand_r" if bone == "hand_r" else "hand_l")
    REPORT["assets_used"].append(f"custom:{kind}-weapon")
    log("fallback weapon built:", kind)


def build_tail(arm, fwd, up):
    """Vanara tail: tapered bezier tube from pelvis sweeping back and up, bound to pelvis."""
    base = eval_bone_head(arm, "pelvis")
    curve = bpy.data.curves.new("TailCurve", 'CURVE')
    curve.dimensions = '3D'
    curve.bevel_depth = 0.045
    curve.bevel_resolution = 3
    curve.taper_object = None
    spline = curve.splines.new('BEZIER')
    pts = [base, base - fwd * 0.35 - up * 0.25, base - fwd * 0.55 + up * 0.05, base - fwd * 0.60 + up * 0.45]
    spline.bezier_points.add(len(pts) - 1)
    for bp, co in zip(spline.bezier_points, pts):
        bp.co = co
        bp.handle_left_type = bp.handle_right_type = 'AUTO'
        bp.radius = 1.0
    obj = bpy.data.objects.new("VanaraTail", curve)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target='MESH')
    obj.data.materials.append(make_material("TailFur", (0.42, 0.30, 0.18), roughness=0.95))
    bind_to_bone(obj, arm, "pelvis")
    REPORT["assets_used"].append("custom:VanaraTail")
    log("tail built at pelvis", tuple(round(v, 2) for v in base))


def build_wings(arm, fwd, up):
    """Jatayu: two large feather-fan wings bound to spine_03, swept back/up."""
    center = eval_bone_head(arm, "spine_03")
    side = fwd.cross(up).normalized()
    feather = make_material("WingFeather", (0.48, 0.34, 0.18), roughness=0.9)
    dark = make_material("WingDark", (0.25, 0.18, 0.10), roughness=0.9)
    objs = []
    for sgn, nm in ((1, "WingR"), (-1, "WingL")):
        for i in range(5):
            t = i / 4.0
            bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.09, radius2=0.0, depth=0.85)
            f = bpy.context.active_object
            f.name = f"{nm}Feather{i}"
            pos = center + side * (sgn * (0.25 + t * 0.55)) - fwd * (0.15 + t * 0.35) + up * (0.12 + (1 - t) * 0.25)
            f.location = pos
            f.rotation_euler = (math.radians(55), 0, sgn * math.radians(-50 - t * 25))
            f.scale = (1.0, 0.35, 1.0)
            bpy.ops.object.transform_apply(scale=True)
            f.data.materials.append(feather if i % 2 == 0 else dark)
            objs.append(f)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    joined = bpy.context.active_object
    joined.name = "JatayuWings"
    bind_to_bone(joined, arm, "spine_03")
    REPORT["assets_used"].append("custom:JatayuWings(10 feather cones)")
    log("wings built at spine_03")


def build_extra_heads(arm, fwd, up, count=2):
    """Trishira etc: extra modelled heads beside the main head, bound to head."""
    head_pos = eval_bone_head(arm, "head")
    side = fwd.cross(up).normalized()
    skin = make_material("ExtraHeadSkin", (0.55, 0.38, 0.30), roughness=0.7)
    gold = make_material("ExtraHeadGold", (0.85, 0.62, 0.18), metallic=1.0, roughness=0.32)
    objs = []
    for i in range(count):
        sgn = 1 if i % 2 == 0 else -1
        lane = (i // 2) + 1
        bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=0.11)
        h = bpy.context.active_object
        h.name = f"ExtraHead{i}"
        h.location = head_pos + side * (sgn * 0.17 * lane) + up * 0.03 + fwd * 0.02
        h.scale = (1.0, 1.15, 1.0)
        bpy.ops.object.transform_apply(scale=True)
        bpy.ops.mesh.primitive_cone_add(vertices=10, radius1=0.055, radius2=0.0, depth=0.13)
        c = bpy.context.active_object
        c.name = f"ExtraHeadCrown{i}"
        c.location = h.location + up * 0.15
        for o, m in ((h, skin), (c, gold)):
            o.data.materials.append(m)
            objs.append(o)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    joined = bpy.context.active_object
    joined.name = "ExtraHeads"
    bind_to_bone(joined, arm, "head")
    REPORT["assets_used"].append(f"custom:ExtraHeads({count})")
    log("extra heads built:", count)


def downscale_textures(root, cid):
    """Resize every image used by scene materials (diffuse <=1024, normal-ish <=512),
    write runtime copies under assets/textures/characters/, repoint datablocks."""
    out_dir = os.path.join(root, "assets", "textures", "characters")
    os.makedirs(out_dir, exist_ok=True)
    done = []
    for img in list(bpy.data.images):
        if img.size[0] == 0 or img.size[1] == 0:
            continue
        name = img.name.lower()
        limit = 512 if ("normal" in name or "bump" in name or "rough" in name) else 1024
        w, h = img.size
        scale = min(1.0, limit / max(w, h))
        if scale < 1.0:
            img.scale(max(1, int(w * scale)), max(1, int(h * scale)))
        safe = "".join(c if c.isalnum() or c in "_-" else "_" for c in img.name)
        if not safe.lower().endswith(".png"):
            safe += ".png"
        dest = os.path.join(out_dir, f"{cid}_{safe}")
        try:
            img.filepath_raw = dest
            img.file_format = 'PNG'
            img.save()
            done.append(os.path.basename(dest))
        except Exception as e:
            REPORT["warnings"].append(f"texture downscale save failed {img.name}: {e}")
    REPORT["textures_downscaled"] = done
    log("textures downscaled:", len(done))


def count_tris(objs):
    total = 0
    for o in objs:
        if o.type == 'MESH':
            total += len(o.data.polygons) * 1  # polygons (mostly tris/quads); report polys*avg
    return total


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--id", required=True)
    ap.add_argument("--root", required=True)
    ap.add_argument("--specs", default=None)
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    args, _ = ap.parse_known_args(argv)
    cid = args.id
    root = args.root
    specs_path = args.specs or os.path.join(root, "tools", "character_pipeline", "characters.json")
    spec = json.load(open(specs_path, encoding="utf-8"))[cid]
    REPORT["character"] = cid
    REPORT["spec"] = spec

    bpy.ops.wm.read_factory_settings(use_empty=True)
    if not enable_mpfb():
        REPORT["fatal"] = "MPFB addon/extension could not be enabled"
        print(json.dumps(REPORT, indent=2))
        return 3
    import bl_ext.blender_org.mpfb as pkg
    from bl_ext.blender_org.mpfb.services.humanservice import HumanService
    from bl_ext.blender_org.mpfb.services.targetservice import TargetService

    roots = user_data_roots()
    macro = TargetService.get_default_macro_info_dict()
    macro["race"] = {"african": 0.0, "asian": 0.0, "caucasian": 0.0}
    macro["race"][spec.get("race", "asian")] = 1.0
    macro["gender"] = 1.0 if spec.get("gender") == "male" else 0.0
    macro["age"] = float(spec.get("age", 0.5))
    macro["muscle"] = float(spec.get("muscle", 0.7))
    macro["weight"] = float(spec.get("weight", 0.5))
    macro["height"] = float(spec.get("height", 0.55))
    macro["proportions"] = 0.5
    macro["cupsize"] = 0.5
    macro["firmness"] = 0.5
    log("macro", macro)
    basemesh = HumanService.create_human(mask_helpers=True, detailed_helpers=True,
                                         extra_vertex_groups=True, feet_on_ground=True,
                                         scale=0.1, macro_detail_dict=macro)
    if basemesh is None:
        REPORT["fatal"] = "create_human returned None"
        print(json.dumps(REPORT, indent=2))
        return 4
    basemesh.name = cid + "_basemesh"
    log("basemesh created", basemesh.name)

    arm = HumanService.add_builtin_rig(basemesh, "game_engine")
    if arm is None:
        REPORT["fatal"] = "add_builtin_rig(game_engine) failed"
        print(json.dumps(REPORT, indent=2))
        return 5
    log("rig added", arm.name, "bones", len(arm.data.bones))

    # skin
    skin_rel = None
    if spec.get("skin_search"):
        p = find_asset(roots, "skins", spec["skin_search"], ".mhmat")
        if p:
            skin_rel = p
            try:
                HumanService.set_character_skin(p, basemesh, skin_type="MAKESKIN")
                REPORT["assets_used"].append("skin:" + os.path.basename(p))
                log("skin applied", p)
            except Exception as e:
                REPORT["warnings"].append(f"skin failed: {e}")
        else:
            REPORT["assets_missing"].append("skin:" + spec["skin_search"])
    # tint (skin materials on basemesh only)
    tint = spec.get("skin_tint") or [1, 1, 1]
    if tint != [1, 1, 1]:
        n = apply_tint_to_object(basemesh, tint, "skin")
        REPORT["tint_materials"] = n
        if n == 0:
            REPORT["warnings"].append("skin tint: no principled base-color link found to multiply")

    bpy.context.view_layer.objects.active = basemesh

    def add_asset(path, atype, label):
        try:
            obj = HumanService.add_mhclo_asset(path, basemesh, asset_type=atype,
                                               material_type="MAKESKIN", subdiv_levels=0,
                                               set_up_rigging=True, interpolate_weights=True,
                                               import_subrig=True, import_weights=True)
            REPORT["assets_used"].append(f"{label}:" + os.path.basename(path))
            log("asset added", label, path, "->", obj.name if obj else None)
            return obj
        except Exception as e:
            REPORT["warnings"].append(f"{label} failed {os.path.basename(path)}: {e}")
            log("asset FAILED", label, path, e)
            return None

    added_clothes = False
    for kw in (spec.get("clothes_search") or []):
        if added_clothes:
            break
        cands = []
        for aroot in roots:
            base = os.path.join(aroot, "clothes")
            if not os.path.isdir(base):
                continue
            for dirpath, _d, files in os.walk(base):
                for f in files:
                    if f.lower().endswith(".mhclo") and kw.lower() in f.lower():
                        # gender filter: never put female_-named garments on male specs
                        if spec.get("gender") == "male" and f.lower().startswith("female_"):
                            continue
                        if spec.get("gender") == "female" and f.lower().startswith("male_"):
                            continue
                        cands.append(os.path.join(dirpath, f))
        cands.sort(key=lambda p: (0 if os.path.basename(p).lower().startswith("male_") else 1, p))
        for p in cands[:1]:
            _co = add_asset(p, "Clothes", "clothes")
            if _co is not None:
                added_clothes = True
                if spec.get("clothes_tint"):
                    apply_tint_to_object(_co, spec["clothes_tint"], "clothes")
    if spec.get("hair"):
        p = find_asset(roots, "hair", spec["hair"], ".mhclo")
        if p:
            add_asset(p, "Hair", "hair")
        else:
            REPORT["assets_missing"].append("hair:" + spec["hair"])
    for sub in ("eyebrows", "eyelashes"):
        p = find_asset(roots, sub, "", ".mhclo")
        if p:
            add_asset(p, "Clothes", sub.rstrip("s"))

    reset_pose(arm)
    fwd, up = facing_and_up(arm)
    REPORT["facing_blender"] = [fwd.x, fwd.y, fwd.z]

    # weapon
    weapon_obj = None
    wsearch = (spec.get("weapon_search") or "").lower()
    wat = spec.get("weapon_attach") or "hand_r"
    if wsearch:
        p = find_asset(roots, "clothes", wsearch, ".mhclo")
        if p:
            weapon_obj = add_asset(p, "Clothes", "weapon")
            if weapon_obj is not None:
                hand = eval_bone_head(arm, wat)
                # move weapon so its bbox center sits at the hand
                import mathutils
                bpy.context.view_layer.update()
                corners = [weapon_obj.matrix_world @ Vector(c) for c in weapon_obj.bound_box]
                center = sum(corners, Vector((0, 0, 0))) / len(corners)
                weapon_obj.location += (hand - center) + fwd * 0.12
                bind_to_bone(weapon_obj, arm, wat)
        if weapon_obj is None:
            if "bow" in wsearch:
                kind = "bow"
            elif "spear" in wsearch:
                kind = "spear"
            elif "axe" in wsearch:
                kind = "axe"
            elif "mace" in wsearch or "club" in wsearch or "gada" in wsearch:
                kind = "mace"
            else:
                kind = "sword"
            build_fallback_weapon(kind, arm, wat, fwd, up)

    if spec.get("ten_head_crown"):
        build_ten_head_crown(arm, fwd, up)
    if spec.get("tail"):
        build_tail(arm, fwd, up)
    if spec.get("wings"):
        build_wings(arm, fwd, up)
    if spec.get("extra_heads"):
        build_extra_heads(arm, fwd, up, int(spec["extra_heads"]))
    if spec.get("ten_heads"):
        build_extra_heads(arm, fwd, up, 9)

    # scale height for giants (armature-level, exported with model)
    sh = float(spec.get("scale_height", 1.0))
    if abs(sh - 1.0) > 0.01:
        arm.scale = (sh, sh, sh)
        bpy.context.view_layer.update()

    make_actions(arm)
    reset_pose(arm)

    # measured stats BEFORE decimation
    mesh_objs = [o for o in bpy.data.objects if o.type == 'MESH']
    polys = count_tris(mesh_objs)
    log("polygons(pre-decimate)=", polys)
    height_m = 0.0
    for o in mesh_objs:
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            height_m = max(height_m, w.z)
    REPORT["height_m"] = round(height_m, 3)
    REPORT["polygons_pre"] = polys
    if polys > 45000:
        ratio = max(0.12, 40000.0 / polys)
        for o in mesh_objs:
            if o.name.startswith(cid) or True:
                mod = o.modifiers.new("DecimateFit", 'DECIMATE')
                mod.ratio = ratio
                bpy.context.view_layer.objects.active = o
                try:
                    bpy.ops.object.modifier_apply(modifier=mod.name)
                except Exception as e:
                    REPORT["warnings"].append(f"decimate failed on {o.name}: {e}")
        mesh_objs = [o for o in bpy.data.objects if o.type == 'MESH']
        REPORT["polygons_post"] = count_tris(mesh_objs)
        REPORT["decimate_ratio"] = ratio
    else:
        REPORT["polygons_post"] = polys

    # save editable blend (packed textures for portability)
    blend_path = os.path.abspath(os.path.join(root, "assets", "blender", cid + ".blend"))
    os.makedirs(os.path.dirname(blend_path), exist_ok=True)
    log("blend target:", repr(blend_path), "cwd:", os.getcwd())
    # NOTE: blend intentionally NOT packed (keeps editable source small and
    # referencing the installed MPFB texture library); downscaled runtime
    # copies are written to assets/textures/characters/ below for the GLB.
    try:
        bpy.ops.wm.save_as_mainfile(filepath=blend_path, check_existing=False, relative_remap=False)
    except TypeError:
        bpy.ops.wm.save_as_mainfile(filepath=blend_path, check_existing=False)
    REPORT["blend_file"] = blend_path
    log("saved blend", blend_path, os.path.getsize(blend_path))

    downscale_textures(root, cid)

    # export GLB
    out_dir = os.path.join(root, "assets", "models", "characters")
    os.makedirs(out_dir, exist_ok=True)
    glb_path = os.path.join(out_dir, cid + ".glb")
    bpy.ops.object.select_all(action='DESELECT')
    for o in bpy.data.objects:
        if o.type in ('MESH', 'ARMATURE'):
            o.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.export_scene.gltf(filepath=glb_path, export_format='GLB', use_selection=True,
                              export_apply=True, export_yup=True, export_skins=True,
                              export_animations=True, export_animation_mode='ACTIONS',
                              export_force_sampling=True, export_nla_strips=False)
    REPORT["glb_file"] = glb_path
    REPORT["glb_bytes"] = os.path.getsize(glb_path)
    log("exported glb", glb_path, REPORT["glb_bytes"])

    # Godot yaw: Blender facing (fx,fy,0) -> glTF (fx, 0, -fy). Fighter forward is -Z,
    # rotation.y = atan2(-d.x, -d.z) for direction d.
    gfx, gfz = fwd.x, -fwd.y
    yaw = math.atan2(-gfx, -gfz)
    sidecar = {
        "id": cid, "yaw_offset_rad": yaw, "height_m": REPORT["height_m"],
        "polygons": REPORT.get("polygons_post"), "actions": REPORT["actions"],
        "weapon_bone": wat if wsearch else None,
        "bones": [b.name for b in arm.data.bones],
        "source": "MPFB2(MakeHuman) via tools/character_pipeline/generate_character.py",
    }
    with open(os.path.join(out_dir, cid + ".json"), "w", encoding="utf-8") as f:
        json.dump(sidecar, f, indent=2)
    with open(os.path.join(out_dir, cid + ".report.json"), "w", encoding="utf-8") as f:
        json.dump(REPORT, f, indent=2, default=str)
    print("GEN_RESULT_JSON_BEGIN")
    print(json.dumps({k: REPORT[k] for k in REPORT if k != "spec"}, indent=2, default=str))
    print("GEN_RESULT_JSON_END")
    return 0


if __name__ == "__main__":
    sys.exit(main())
