"""Create a blank MetaHumanCharacter asset from a manifest (env DHARMA_CHAR_CONFIG).

Uses Epic's MetaHumanCharacterFactoryNew (same pattern as the official
example_create_asset.py). Run only when manifest.source_asset is missing.
NOTE: creating the blank asset is local; auto-rigging/texture download in the
export step still require an interactive Epic account login (see
ASSET_PIPELINE_STATUS.md blocker B1).
Prints UE_CREATE_JSON_BEGIN ... UE_CREATE_JSON_END.
"""
import json
import os
import unreal

cfg = json.load(open(os.environ["DHARMA_CHAR_CONFIG"], encoding="utf-8"))
out = {"char_id": cfg["char_id"], "source_asset": cfg["source_asset"]}
path_pkg, _, name = cfg["source_asset"].rpartition("/")
eas = unreal.EditorAssetLibrary
if eas.does_asset_exist(cfg["source_asset"]):
    out["result"] = "already-exists"
else:
    tools = unreal.AssetToolsHelpers.get_asset_tools()
    char = tools.create_asset(
        asset_name=name,
        package_path=path_pkg,
        asset_class=unreal.MetaHumanCharacter,
        factory=unreal.new_object(type=unreal.MetaHumanCharacterFactoryNew),
    )
    out["created"] = char is not None
    if char:
        out["saved"] = eas.save_asset(cfg["source_asset"], only_if_is_dirty=False)
print("UE_CREATE_JSON_BEGIN"); print(json.dumps(out, indent=2, default=str)); print("UE_CREATE_JSON_END")
