"""Apply local hair wardrobe and request UE Optimized Medium assembly."""
import unreal as ue

sub = ue.get_editor_subsystem(ue.MetaHumanCharacterEditorSubsystem)
lib = ue.EditorAssetLibrary
for name, hair in (("Rama", "WI_Hair_S_UpdoBuns"), ("Ravana", "WI_Hair_S_PulledBack")):
    character = ue.load_asset(f"/Game/MetaHumans/Authoring/MH_{name}")
    assert character
    assert sub.try_add_object_to_edit(character)
    try:
        groom = ue.load_asset("/MetaHumanCharacter/Optional/Grooms/Bindings/Hair/" + hair)
        if groom:
            collection = character.internal_collection
            key = collection.try_add_item_from_wardrobe_item("Hair", groom)
            selection = ue.MetaHumanPipelineSlotSelection(slot_name="Hair", selected_item=key)
            selected = collection.default_instance.try_add_slot_selection(selection)
            lib.save_loaded_asset(character, False)
            ue.log(f"DHARMA MH HAIR {name}: {selected}")
        request = ue.MetaHumanCharacterAutoRiggingRequestParams()
        request.blocking = True
        request.report_progress = False
        request.rig_type = ue.MetaHumanRigType.JOINTS_ONLY
        ue.log(f"DHARMA MH requesting joints-only rig for {name}")
        sub.request_auto_rigging(character, request)
        lib.save_loaded_asset(character, False)
        params = ue.MetaHumanCharacterEditorBuildParameters()
        params.pipeline_type = ue.MetaHumanDefaultPipelineType.OPTIMIZED
        params.pipeline_quality = ue.MetaHumanQualityLevel.MEDIUM
        params.absolute_build_path = "/Game/MetaHumans/Gameplay"
        params.common_folder_path = "/Game/MetaHumans/Gameplay/Common"
        result = sub.build_meta_human(character, params)
        ue.log(f"DHARMA MH ASSEMBLY {name}: {result}")
    finally:
        sub.remove_object_to_edit(character)
