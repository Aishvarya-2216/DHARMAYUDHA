"""Download texture sources for the saved rigs and build gameplay assemblies."""
import os
from pathlib import Path
import unreal as ue

quality_name = os.environ.get("DHARMA_ASSEMBLY_QUALITY", "MEDIUM").upper()
quality = {"LOW": ue.MetaHumanQualityLevel.LOW, "MEDIUM": ue.MetaHumanQualityLevel.MEDIUM}[quality_name]
sub = ue.get_editor_subsystem(ue.MetaHumanCharacterEditorSubsystem)
library = ue.EditorAssetLibrary
failures = []
for name in os.environ.get("DHARMA_ASSEMBLY_FIGHTERS", "Rama,Ravana").split(","):
    character = ue.load_asset(f"/Game/MetaHumans/Authoring/MH_{name}")
    assert character and sub.try_add_object_to_edit(character), name
    try:
        if not sub.can_build_meta_human(character):
            request = ue.MetaHumanCharacterTextureRequestParams()
            request.blocking = True
            request.report_progress = False
            ue.log(f"DHARMA MH TEXTURES requested {name}")
            sub.request_texture_sources(character, request)
            library.save_loaded_asset(character, False)
        if not sub.can_build_meta_human(character, True):
            failures.append(name)
            continue
        params = ue.MetaHumanCharacterEditorBuildParameters()
        params.pipeline_type = ue.MetaHumanDefaultPipelineType.OPTIMIZED
        params.pipeline_quality = quality
        params.absolute_build_path = "/Game/MetaHumans/Gameplay"
        params.common_folder_path = "/Game/MetaHumans/Gameplay/Common"
        build_ok = True
        try:
            sub.build_meta_human(character, params)
        except Exception as e:
            ue.log(f"DHARMA MH BUILD FAIL {name}: {e}")
            build_ok = False
        if not build_ok:
            raise RuntimeError(f"Optimized {quality_name} assembly failed for {name} (build_meta_human raised)")
        outputs = library.list_assets(f"{params.absolute_build_path}/MH_{name}", recursive=True)
        disk_folder = Path(ue.Paths.project_content_dir()).resolve() / "MetaHumans" / "Gameplay" / f"MH_{name}"
        filled = list(disk_folder.rglob("*.uasset"))
        blueprint = [p for p in outputs if isinstance(library.load_asset(p), ue.Blueprint)]
        iris = [p for p in outputs if "Iris" in p or "EyeIris" in p]
        groom = [p for p in outputs if "Groom" in p or "PreBakedGroom" in p]
        if not filled:
            raise RuntimeError(f"Optimized {quality_name} produced no disk assets for {name}")
        if not blueprint:
            raise RuntimeError(f"Optimized {quality_name} produced no gameplay Blueprint for {name}")
        if not iris:
            raise RuntimeError(f"Optimized {quality_name} produced no baked iris textures for {name}")
        if not groom:
            raise RuntimeError(f"Optimized {quality_name} produced no baked groom textures for {name}")
        ue.log(f"DHARMA MH OPTIMIZED {quality_name} {name}: {len(outputs)} output assets, "
               f"blueprint={len(blueprint)}, iris={len(iris)}, groom={len(groom)}")
    finally:
        sub.remove_object_to_edit(character)
if failures:
    raise RuntimeError(f"Characters not assembly-ready after texture requests: {failures}")
