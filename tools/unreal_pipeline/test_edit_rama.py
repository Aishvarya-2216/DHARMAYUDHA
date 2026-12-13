"""Step 2: test-editing a DUPLICATE of /Game/rama through the MetaHuman Python API.

Duplicates /Game/rama -> /Game/_PipelineTests/rama_test, commits a small skin
change, saves, reloads and verifies. The original /Game/rama is never modified.
Prints UE_EDITTEST_JSON_BEGIN ... UE_EDITTEST_JSON_END.
"""
import json
import unreal

out = {}
src = "/Game/rama"
dst = "/Game/_PipelineTests/rama_test"
eas = unreal.EditorAssetLibrary
if eas.does_asset_exist(dst):
    eas.delete_asset(dst)
out["duplicate_ok"] = eas.duplicate_asset(src, dst)
char = unreal.load_asset(dst)
out["loaded"] = char is not None
sub = unreal.get_editor_subsystem(unreal.MetaHumanCharacterEditorSubsystem)
out["add_for_edit"] = sub.try_add_object_to_edit(char) if char else False
try:
    # inventory body constraints (names used later by customize_character.py)
    try:
        cons = sub.get_body_constraints(char)
        out["body_constraints"] = [
            {"name": str(c.name), "is_active": bool(c.is_active),
             "target_measurement": float(c.target_measurement)} for c in cons
        ]
    except Exception as e:
        out["body_constraints_error"] = str(e)

    skin = unreal.MetaHumanCharacterSkinProperties()
    skin.u = 0.45
    skin.v = 0.52
    skin.show_top_underwear = True
    skin.body_texture_index = 2
    skin.face_texture_index = 3
    skin.roughness = 0.62
    settings = unreal.MetaHumanCharacterSkinSettings()
    settings.skin = skin
    settings.enable_texture_overrides = False
    char.preview_material_type = unreal.MetaHumanCharacterSkinPreviewMaterial.EDITABLE
    sub.commit_skin_settings(char, settings)
    out["skin_committed"] = True
finally:
    if char and sub.is_object_added_for_editing(char):
        sub.remove_object_to_edit(char)

out["saved"] = eas.save_asset(dst, only_if_is_dirty=False)
reloaded = unreal.load_asset(dst)
out["reloaded"] = {"name": reloaded.get_name(), "class": reloaded.get_class().get_name(),
                   "path": reloaded.get_path_name()} if reloaded else None
out["original_untouched_path"] = src
print("UE_EDITTEST_JSON_BEGIN")
print(json.dumps(out, indent=2, default=str))
print("UE_EDITTEST_JSON_END")
