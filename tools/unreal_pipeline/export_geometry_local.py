"""Local-only export path (no cloud steps): assembly build -> geometry export
-> FBX export of every exported SkeletalMesh. Skips auto-rig/texture download
(Epic-login gated, blocker B1 in ASSET_PIPELINE_STATUS.md).
Env: DHARMA_CHAR_ID, DHARMA_EXPORT_DIR. Prints UE_GEOMETA_JSON_BEGIN...END.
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
char = unreal.load_asset(f"/Game/Dharmayudha/{cid}_mh")
if not char:
    out["error"] = "work asset missing"
    print("UE_GEOMETA_JSON_BEGIN"); print(json.dumps(out, indent=2, default=str)); print("UE_GEOMETA_JSON_END")
    raise SystemExit(3)
out["added_for_edit"] = sub.try_add_object_to_edit(char)
try:
    unreal.log("UE_GEOMETA_STEP build_meta_human begin")
    build = unreal.MetaHumanCharacterEditorBuildParameters()
    build.pipeline_type = unreal.MetaHumanDefaultPipelineType.OPTIMIZED
    build.pipeline_quality = unreal.MetaHumanQualityLevel.MEDIUM
    build.absolute_build_path = f"/Game/Export/{cid}_Built"
    build.enable_wardrobe_item_validation = False
    sub.build_meta_human(character=char, params=build)
    out["built_assets"] = eas.list_assets(build.absolute_build_path, recursive=True)

    unreal.log("UE_GEOMETA_STEP geometry_export begin")
    geo = unreal.MetaHumanGeometryExportParams()
    geo.project_path = f"/Game/Export/{cid}"
    geo.head_skeletal_mesh = True
    geo.body_skeletal_mesh = True
    geo.full_body_skeletal_mesh = True
    geo.overwrite_existing_assets = True
    unreal.MetaHumanCharacterExportBlueprintLibrary.export_geometry(char, geo)
    assets = eas.list_assets(geo.project_path, recursive=True)
    out["geometry_assets"] = assets

    unreal.log("UE_GEOMETA_STEP fbx_export begin")
    tools = unreal.AssetToolsHelpers.get_asset_tools()
    fbx_done = []
    for apath in assets:
        obj = unreal.load_asset(apath)
        if obj and obj.get_class().get_name() == "SkeletalMesh":
            fname = os.path.join(export_dir, obj.get_name() + ".fbx")
            task = unreal.AssetExportTask()
            task.object = obj
            task.filename = fname
            task.automated = True
            task.replace_existing = True
            tools.export_asset_tasks([task])
            fbx_done.append({"asset": apath, "fbx": fname, "exists": os.path.exists(fname),
                             "bytes": os.path.getsize(fname) if os.path.exists(fname) else 0})
    out["fbx"] = fbx_done
finally:
    if sub.is_object_added_for_editing(char):
        sub.remove_object_to_edit(char)
print("UE_GEOMETA_JSON_BEGIN"); print(json.dumps(out, indent=2, default=str)); print("UE_GEOMETA_JSON_END")
