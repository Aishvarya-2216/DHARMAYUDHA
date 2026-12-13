"""Read-only probe: UE Python + MetaHuman API + /Game/rama inspection.

Run via tools/unreal_pipeline/run_unreal_python.ps1 -Script probe_unreal.py
Prints UE_PROBE_JSON_BEGIN ... UE_PROBE_JSON_END with findings.
"""
import json
import unreal

out = {"engine": None, "api": {}, "assets": {}}
try:
    out["engine"] = unreal.SystemLibrary.get_engine_version()
except Exception as e:
    out["engine_error"] = str(e)

for name in (
    "MetaHumanCharacterEditorSubsystem",
    "MetaHumanCharacterExportBlueprintLibrary",
    "MetaHumanCharacterSkinSettings",
    "MetaHumanCharacterAutoRiggingRequestParams",
    "MetaHumanDCCExportParams",
    "MetaHumanGeometryExportParams",
    "MetaHumanCharacterTextureRequestParams",
    "MetaHumanCharacterEditorBuildParameters",
):
    out["api"][name] = hasattr(unreal, name)

sub = None
try:
    sub = unreal.get_editor_subsystem(unreal.MetaHumanCharacterEditorSubsystem)
    out["api"]["subsystem"] = sub is not None
    if sub:
        out["api"]["subsystem_methods"] = [
            m for m in (
                "try_add_object_to_edit", "remove_object_to_edit", "is_object_added_for_editing",
                "commit_skin_settings", "get_body_constraints", "set_body_constraints",
                "commit_body_state", "request_auto_rigging", "request_texture_sources",
                "build_meta_human",
            ) if hasattr(sub, m)
        ]
except Exception as e:
    out["api"]["subsystem_error"] = str(e)

for path in ("/Game/rama", "/Game/Characters/rama"):
    try:
        asset = unreal.load_asset(path)
        if asset:
            info = {"name": asset.get_name(), "class": asset.get_class().get_name(),
                    "path": asset.get_path_name()}
            for prop in ("has_high_resolution_textures", "preview_material_type"):
                try:
                    info[prop] = str(getattr(asset, prop))
                except Exception as e:
                    info[prop + "_error"] = str(e)
            out["assets"][path] = info
    except Exception as e:
        out["assets"][path] = {"error": str(e)}

print("UE_PROBE_JSON_BEGIN")
print(json.dumps(out, indent=2, default=str))
print("UE_PROBE_JSON_END")
