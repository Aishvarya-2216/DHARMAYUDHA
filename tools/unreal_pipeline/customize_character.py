"""Customize one MetaHuman character from a JSON manifest (env DHARMA_CHAR_CONFIG).

Flow: duplicate manifest.source_asset -> manifest.work_asset (source never
modified), add-for-edit, commit skin settings + body constraints, save.
Prints UE_CUSTOMIZE_JSON_BEGIN ... UE_CUSTOMIZE_JSON_END.
"""
import json
import os
import unreal

cfg_path = os.environ.get("DHARMA_CHAR_CONFIG", "")
out = {"config": cfg_path}
cfg = json.load(open(cfg_path, encoding="utf-8"))
out["char_id"] = cfg["char_id"]
src, dst = cfg["source_asset"], cfg["work_asset"]
eas = unreal.EditorAssetLibrary
sub = unreal.get_editor_subsystem(unreal.MetaHumanCharacterEditorSubsystem)

if not eas.does_asset_exist(src):
    out["error"] = f"source asset missing: {src} (create the MetaHuman Character in the UE editor first)"
    print("UE_CUSTOMIZE_JSON_BEGIN"); print(json.dumps(out, indent=2, default=str)); print("UE_CUSTOMIZE_JSON_END")
    raise SystemExit(3)

if eas.does_asset_exist(dst):
    eas.delete_asset(dst)
dup = eas.duplicate_asset(src, dst)
out["duplicate_ok"] = bool(dup)
char = unreal.load_asset(dst)
out["added_for_edit"] = sub.try_add_object_to_edit(char)
try:
    sk = cfg.get("skin", {})
    skin = unreal.MetaHumanCharacterSkinProperties()
    skin.u = float(sk.get("u", 0.5)); skin.v = float(sk.get("v", 0.5))
    skin.roughness = float(sk.get("roughness", 0.65))
    skin.body_texture_index = int(sk.get("body_texture_index", 2))
    skin.face_texture_index = int(sk.get("face_texture_index", 3))
    skin.show_top_underwear = bool(sk.get("show_top_underwear", True))
    settings = unreal.MetaHumanCharacterSkinSettings()
    settings.skin = skin
    char.preview_material_type = unreal.MetaHumanCharacterSkinPreviewMaterial.EDITABLE
    sub.commit_skin_settings(char, settings)
    out["skin_committed"] = True

    targets = cfg.get("body_constraints_cm", {})
    if targets:
        cons = sub.get_body_constraints(char)
        cmap = {str(c.name).lower().replace(" ", "_"): c for c in cons}
        applied = []
        for name, val in targets.items():
            key = name.lower().replace(" ", "_")
            if key in cmap:
                cmap[key].is_active = True
                cmap[key].target_measurement = float(val)
                applied.append(name)
            else:
                out.setdefault("constraint_missing", []).append(name)
        sub.set_body_constraints(char, list(cmap.values()))
        sub.commit_body_state(char)
        out["body_constraints_applied"] = applied
finally:
    if sub.is_object_added_for_editing(char):
        sub.remove_object_to_edit(char)
out["saved"] = eas.save_asset(dst, only_if_is_dirty=False)
out["work_asset"] = dst
print("UE_CUSTOMIZE_JSON_BEGIN"); print(json.dumps(out, indent=2, default=str)); print("UE_CUSTOMIZE_JSON_END")
