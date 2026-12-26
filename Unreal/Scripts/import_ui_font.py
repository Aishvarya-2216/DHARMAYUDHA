"""Import the OFL-licensed Cinzel display font as a runtime UFont for the HUD.

Run with the Unreal Editor Python commandlet:
  UnrealEditor-Cmd.exe Dharmayudha.uproject -run=pythonscript -script=Scripts/import_ui_font.py -unattended -nop4 -nullrhi
"""
from pathlib import Path

import unreal as ue

project = Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir()))
source = project.parent / "Cinzel.ttf"
if not source.exists():
    raise RuntimeError("Cinzel.ttf not found at " + str(source))

assets = ue.AssetToolsHelpers.get_asset_tools()
library = ue.EditorAssetLibrary
path = "/Game/UI/Fonts"

task = ue.AssetImportTask()
task.filename = str(source)
task.destination_path = path
task.destination_name = "Cinzel_Regular"
task.automated = True
task.replace_existing = True
task.save = True
assets.import_asset_tasks([task])
objects = task.get_objects()
face = next((obj for obj in objects if isinstance(obj, ue.FontFace)), None)
if not face:
    raise RuntimeError("FontFace import failed: %s" % [type(obj).__name__ for obj in objects])
ue.log("DHARMA FONT face %s" % face.get_path_name())

font_path = path + "/Cinzel"
if library.does_asset_exist(font_path):
    font = library.load_asset(font_path)
else:
    font = assets.create_asset("Cinzel", path, ue.Font, ue.FontFactory())

font.set_editor_property("font_cache_type", ue.FontCacheType.RUNTIME)
font.set_editor_property("legacy_font_size", 48)
composite = font.get_editor_property("composite_font")
typeface = composite.get_editor_property("default_typeface")
entries = list(typeface.get_editor_property("fonts"))
entry = ue.TypefaceEntry()
entry.set_editor_property("name", "Regular")
entry.set_editor_property("font", face)
entries.append(entry)
typeface.set_editor_property("fonts", entries)
composite.set_editor_property("default_typeface", typeface)
font.set_editor_property("composite_font", composite)
library.save_loaded_asset(font)
ue.log("DHARMA FONT ready %s" % font.get_path_name())
