import unreal as ue
sub = ue.get_editor_subsystem(ue.MetaHumanCharacterEditorSubsystem)
lib = ue.EditorAssetLibrary
for name in ("Rama", "Ravana"):
    character = ue.load_asset(f"/Game/MetaHumans/Authoring/MH_{name}")
    assert character and sub.try_add_object_to_edit(character), name
    try:
        if not sub.can_build_meta_human(character):
            request = ue.MetaHumanCharacterTextureRequestParams()
            request.blocking = True
            request.report_progress = False
            sub.request_texture_sources(character, request)
        assert lib.save_loaded_asset(character, False)
        ready = sub.can_build_meta_human(character, True)
        ue.log(f"DHARMA MH TEXTURE READY {name}: {ready}")
    finally:
        sub.remove_object_to_edit(character)
