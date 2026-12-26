"""Create saved MetaHuman authoring assets in the fighting-game project."""
import unreal as ue

ROOT = "/Game/MetaHumans/Authoring"
PRESETS = "/MetaHumanCharacter/Optional/Presets/"
library = ue.EditorAssetLibrary
sub = ue.get_editor_subsystem(ue.MetaHumanCharacterEditorSubsystem)


def create(name, preset, height, tone, iris_tone, width):
    path = f"{ROOT}/MH_{name}"
    original = ue.load_asset(PRESETS + preset)
    assert isinstance(original, ue.MetaHumanCharacter), preset
    if library.does_asset_exist(path):
        ue.log(f"DHARMA MH already present {path}")
        return
    character = library.duplicate_asset(PRESETS + preset, path)
    assert character and sub.try_add_object_to_edit(character), path
    try:
        constraints = sub.get_body_constraints(character)
        stature = next(c for c in constraints if str(c.name).lower() == "height")
        stature.is_active = True
        stature.target_measurement = height
        sub.set_body_constraints(character, list(constraints))
        sub.commit_body_state(character)
        landmarks = sub.get_face_landmarks(character)
        if landmarks:
            center = sum(point.x for point in landmarks) / len(landmarks)
            deltas = [ue.Vector((point.x-center)*width, 0, 0) for point in landmarks]
            sub.translate_face_landmarks(character, list(range(len(deltas))), deltas)
            sub.commit_face_state(character)
        skin = character.skin_settings
        values = skin.skin
        values.u, values.v, values.roughness = tone
        skin.skin = values
        sub.commit_skin_settings(character, skin)
        eyes = character.eyes_settings
        for side in ("eye_left", "eye_right"):
            eye = getattr(eyes, side)
            iris = eye.iris
            iris.primary_color_u, iris.primary_color_v = iris_tone
            eye.iris = iris
            setattr(eyes, side, eye)
        sub.commit_eyes_settings(character, eyes)
        assert library.save_loaded_asset(character, False)
        ue.log(f"DHARMA MH CREATED {path} preset={preset} height={height} landmarks={len(landmarks)}")
    finally:
        sub.remove_object_to_edit(character)


create("Rama", "Mateo", 183.0, (.47,.39,.55), (.28,.20), -.024)
create("Ravana", "Dominic", 199.0, (.58,.48,.64), (.19,.18), .034)
