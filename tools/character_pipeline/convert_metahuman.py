#!/usr/bin/env python3
"""Convert a MetaHuman DCC/FBX export into a Godot-ready GLB fighter.

Usage:
  blender --background --python tools/character_pipeline/convert_metahuman.py -- \
      --id rama --root C:/path/to/dharmayudha \
      --fbx-dir C:/.../ue_exports/rama [--diffuse-max 2048]

Method (animation retarget): the MH meshes are merged, uniformly scaled to the
reference MPFB fighter's height, then skinned to the existing game_engine
armature (loaded from assets/blender/<id>.blend) with automatic weights, so the
project's 17 baked combat actions drive the MetaHuman mesh unchanged.
Textures are downscaled (diffuse <= --diffuse-max, others <=1024) and the mesh
decimated to ~45k polys. Output: assets/models/characters/<id>_mh.glb + sidecars
(<id>_mh.json / .report.json). The live <id>.glb is NOT overwritten by this script.
"""
import argparse, json, math, os, sys
import bpy
from mathutils import Vector

REPORT = {"warnings": [], "steps": []}


def log(*a):
    print("[MHCONV]", *a, flush=True)


def find_fbxs(fbx_dir):
    out = []
    for dp, _dn, fn in os.walk(fbx_dir):
        for f in fn:
            if f.lower().endswith(".fbx"):
                out.append(os.path.join(dp, f))
    return sorted(out)


def mesh_height(objs):
    h = 0.0
    for o in objs:
        if o.type == 'MESH':
            for c in o.bound_box:
                h = max(h, (o.matrix_world @ Vector(c)).z)
    return h


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--id", required=True)
    ap.add_argument("--root", required=True)
    ap.add_argument("--fbx-dir", required=True)
    ap.add_argument("--diffuse-max", type=int, default=2048)
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    args, _ = ap.parse_known_args(argv)
    cid, root = args.id, args.root
    REPORT["character"] = cid
    REPORT["fbx_dir"] = args.fbx_dir

    bpy.ops.wm.read_factory_settings(use_empty=True)
    fbx_files = find_fbxs(args.fbx_dir)
    REPORT["fbx_files"] = [os.path.basename(p) for p in fbx_files]
    if not fbx_files:
        REPORT["fatal"] = "no .fbx files under fbx_dir"
        print("MHCONV_RESULT_JSON_BEGIN"); print(json.dumps(REPORT, indent=2, default=str)); print("MHCONV_RESULT_JSON_END")
        return 3
    for p in fbx_files:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.fbx(filepath=p)
        REPORT["steps"].append(f"imported {os.path.basename(p)}: {[o.name for o in bpy.data.objects if o not in before]}")
        log("imported", p)

    mh_meshes = [o for o in bpy.data.objects if o.type == 'MESH']
    REPORT["mh_meshes"] = [(o.name, len(o.data.polygons)) for o in mh_meshes]
    if not mh_meshes:
        REPORT["fatal"] = "no meshes in FBX exports"
        print("MHCONV_RESULT_JSON_BEGIN"); print(json.dumps(REPORT, indent=2, default=str)); print("MHCONV_RESULT_JSON_END")
        return 4
    mh_height = mesh_height(mh_meshes)
    REPORT["mh_height_pre_scale"] = round(mh_height, 3)
    log("MH meshes:", REPORT["mh_meshes"], "height:", mh_height)

    # Load reference game_engine armature + actions from the MPFB .blend.
    ref_blend = os.path.join(root, "assets", "blender", cid + ".blend")
    ref_sidecar = os.path.join(root, "assets", "models", "characters", cid + ".json")
    target_h = 1.674
    action_names = []
    if os.path.exists(ref_sidecar):
        sc = json.load(open(ref_sidecar, encoding="utf-8"))
        target_h = float(sc.get("height_m") or target_h)
        action_names = list(sc.get("actions") or [])
    REPORT["target_height"] = target_h
    if os.path.exists(ref_blend):
        with bpy.data.libraries.load(ref_blend, link=False) as (data_from, data_to):
            data_to.objects = [n for n in data_from.objects]
            data_to.actions = [n for n in data_from.actions]
        arm = None
        for o in bpy.data.objects:
            if o.type == 'ARMATURE' and o not in mh_meshes:
                arm = o
                break
        if arm is None:
            REPORT["fatal"] = "reference armature not found in " + ref_blend
            print("MHCONV_RESULT_JSON_BEGIN"); print(json.dumps(REPORT, indent=2, default=str)); print("MHCONV_RESULT_JSON_END")
            return 5
        bpy.context.collection.objects.link(arm)
        for act in bpy.data.actions:
            if act.name in action_names:
                act.use_fake_user = True
        # actions appended may collide names; keep all
        REPORT["ref_armature"] = arm.name
        REPORT["ref_actions"] = [a.name for a in bpy.data.actions]
        log("ref armature:", arm.name, "actions:", REPORT["ref_actions"])
        ref_h = mesh_height([o for o in bpy.data.objects if o.type == 'MESH' and o not in mh_meshes])
        REPORT["ref_height"] = round(ref_h, 3)
    else:
        REPORT["fatal"] = "reference blend missing: " + ref_blend
        print("MHCONV_RESULT_JSON_BEGIN"); print(json.dumps(REPORT, indent=2, default=str)); print("MHCONV_RESULT_JSON_END")
        return 6

    # Merge MH meshes into one, scale to target height, drop MH armature(s).
    bpy.ops.object.select_all(action='DESELECT')
    for o in mh_meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = mh_meshes[0]
    bpy.ops.object.join()
    mh = bpy.context.active_object
    mh.name = cid + "_mh_body"
    if mh_height > 0.01:
        s = target_h / mh_height
        mh.scale = (s, s, s)
        bpy.context.view_layer.update()
        bpy.ops.object.transform_apply(scale=True)
        REPORT["scale_applied"] = round(s, 4)
    for o in [o for o in bpy.data.objects if o.type == 'ARMATURE' and o != arm]:
        bpy.data.objects.remove(o, do_unlink=True)
    # remove MH armature modifiers left on merged mesh
    for mod in list(mh.modifiers):
        if mod.type == 'ARMATURE':
            mh.modifiers.remove(mod)

    # Skin to reference armature with automatic weights (retarget route v1).
    bpy.ops.object.select_all(action='DESELECT')
    mh.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.parent_set(type='ARMATURE_AUTO')
    REPORT["skinned_to"] = arm.name
    log("skinned (ARMATURE_AUTO) to", arm.name)

    # Decimate to ~45k.
    polys = len(mh.data.polygons)
    REPORT["polys_pre_decimate"] = polys
    if polys > 45000:
        ratio = max(0.08, 45000.0 / polys)
        mod = mh.modifiers.new("DecimateFit", 'DECIMATE')
        mod.ratio = ratio
        bpy.context.view_layer.objects.active = mh
        try:
            bpy.ops.object.modifier_apply(modifier=mod.name)
            REPORT["decimate_ratio"] = round(ratio, 3)
        except Exception as e:
            REPORT["warnings"].append(f"decimate failed: {e}")
    REPORT["polys_post"] = len(mh.data.polygons)

    # Downscale textures (diffuse <= diffuse-max, others <=1024), save copies.
    out_tex = os.path.join(root, "assets", "textures", "characters")
    os.makedirs(out_tex, exist_ok=True)
    done = []
    for img in list(bpy.data.images):
        if img.size[0] == 0:
            continue
        nm = img.name.lower()
        limit = args.diffuse_max if ("diffuse" in nm or "base" in nm or "color" in nm or "albedo" in nm) else 1024
        w, h = img.size
        scf = min(1.0, limit / max(w, h))
        if scf < 1.0:
            img.scale(max(1, int(w * scf)), max(1, int(h * scf)))
        safe = "".join(c if c.isalnum() or c in "_-" else "_" for c in img.name)
        if not safe.lower().endswith(".png"):
            safe += ".png"
        try:
            img.filepath_raw = os.path.join(out_tex, f"{cid}_mh_{safe}")
            img.file_format = 'PNG'
            img.save()
            done.append(os.path.basename(img.filepath_raw))
        except Exception as e:
            REPORT["warnings"].append(f"texture save failed {img.name}: {e}")
    REPORT["textures"] = done
    log("textures:", done)

    mh.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    out_dir = os.path.join(root, "assets", "models", "characters")
    os.makedirs(out_dir, exist_ok=True)
    glb_path = os.path.join(out_dir, cid + "_mh.glb")
    # ensure every ref action has fake user so ACTIONS export includes them
    for act in bpy.data.actions:
        act.use_fake_user = True
    bpy.ops.export_scene.gltf(filepath=glb_path, export_format='GLB', use_selection=True,
                              export_apply=True, export_yup=True, export_skins=True,
                              export_animations=True, export_animation_mode='ACTIONS',
                              export_force_sampling=True, export_nla_strips=False)
    REPORT["glb_file"] = glb_path
    REPORT["glb_bytes"] = os.path.getsize(glb_path)
    sidecar = {"id": cid + "_mh", "for_char_id": cid, "yaw_offset_rad": math.pi,
               "height_m": target_h, "polygons": REPORT["polys_post"],
               "actions": action_names,
               "source": "Unreal MetaHuman via tools/unreal_pipeline + convert_metahuman.py",
               "bones": [b.name for b in arm.data.bones]}
    with open(os.path.join(out_dir, cid + "_mh.json"), "w", encoding="utf-8") as f:
        json.dump(sidecar, f, indent=2)
    with open(os.path.join(out_dir, cid + "_mh.report.json"), "w", encoding="utf-8") as f:
        json.dump(REPORT, f, indent=2, default=str)
    print("MHCONV_RESULT_JSON_BEGIN"); print(json.dumps(REPORT, indent=2, default=str)); print("MHCONV_RESULT_JSON_END")
    return 0


if __name__ == "__main__":
    sys.exit(main())
