"""Export one customized MetaHuman character (env: DHARMA_CHAR_ID, DHARMA_EXPORT_DIR).

Flow (per official Epic examples example_auto_rig / example_download_textures /
example_export_tools): load /Game/Dharmayudha/<id>_mh, add-for-edit ->
request_auto_rigging(JOINTS_ONLY, blocking) -> request_texture_sources(blocking)
-> geometry export to /Game/Export/<id> -> DCC export (FBX + textures) to
DHARMA_EXPORT_DIR. Prints UE_EXPORT_JSON_BEGIN ... UE_EXPORT_JSON_END.
"""
import json
import os
import unreal

cid = os.environ.get("DHARMA_CHAR_ID", "rama")
export_dir = os.environ.get("DHARMA_EXPORT_DIR", r"C:\Users\aish1\AppData\Local\Temp\kilo\ue_exports")
out = {"char_id": cid, "export_dir": export_dir}
os.makedirs(export_dir, exist_ok=True)
eas = unreal.EditorAssetLibrary
sub = unreal.get_editor_subsystem(unreal.MetaHumanCharacterEditorSubsystem)
asset_path = f"/Game/Dharmayudha/{cid}_mh"
char = unreal.load_asset(asset_path)
if not char:
    out["error"] = f"work asset missing: {asset_path} (run customize_character.py first)"
    print("UE_EXPORT_JSON_BEGIN"); print(json.dumps(out, indent=2, default=str)); print("UE_EXPORT_JSON_END")
    raise SystemExit(3)
out["added_for_edit"] = sub.try_add_object_to_edit(char)
try:
    unreal.log("UE_EXPORT_STEP auto_rig begin (requires Epic login; see ASSET_PIPELINE_STATUS.md B1)")
    rig = unreal.MetaHumanCharacterAutoRiggingRequestParams()
    rig.blocking = True
    rig.report_progress = False
    rig.rig_type = unreal.MetaHumanRigType.JOINTS_ONLY
    sub.request_auto_rigging(char, rig)
    out["auto_rig_requested"] = True
    unreal.log("UE_EXPORT_STEP texture_sources begin")

    tex = unreal.MetaHumanCharacterTextureRequestParams()
    tex.blocking = True
    tex.report_progress = False
    sub.request_texture_sources(char, tex)
    out["hi_res_textures"] = bool(char.has_high_resolution_textures)
    if not out["hi_res_textures"]:
        unreal.log_error("UE_EXPORT_STEP hi-res textures unavailable (Epic login required, blocker B1); "
                         "geometry/DCC prereqs unmet - downstream results must be treated as failed")
    unreal.log("UE_EXPORT_STEP geometry_export begin")

    geo = unreal.MetaHumanGeometryExportParams()
    geo.project_path = f"/Game/Export/{cid}"
    geo.head_skeletal_mesh = True
    geo.body_skeletal_mesh = True
    geo.full_body_skeletal_mesh = True
    geo.overwrite_existing_assets = True
    unreal.MetaHumanCharacterExportBlueprintLibrary.export_geometry(char, geo)
    out["geometry_assets"] = eas.list_assets(geo.project_path, recursive=True)

    dcc = unreal.MetaHumanDCCExportParams()
    dcc.external_path = export_dir
    dcc.bake_make_up = True
    dcc.compress_in_zip_file = False
    unreal.MetaHumanCharacterExportBlueprintLibrary.export_dcc(char, dcc)
    out["dcc_files"] = sorted(os.listdir(export_dir))
finally:
    if sub.is_object_added_for_editing(char):
        sub.remove_object_to_edit(char)
print("UE_EXPORT_JSON_BEGIN"); print(json.dumps(out, indent=2, default=str)); print("UE_EXPORT_JSON_END")
