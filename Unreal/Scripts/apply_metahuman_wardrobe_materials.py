"""Apply saffron cloth and dark metal to the imported wardrobe candidates."""
import unreal as ue

library = ue.EditorAssetLibrary
edit = ue.MaterialEditingLibrary
root = "/Game/MetaHumans/WearableMaterials"
wardrobe = "/Game/MetaHumans/WardrobeCandidates"


def color_material(name, tint):
    path = f"{root}/{name}/M_{name}"
    material = ue.load_asset(path)
    sample = edit.get_material_property_input_node(material, ue.MaterialProperty.MP_BASE_COLOR)
    if isinstance(sample, ue.MaterialExpressionMultiply):
        return material
    multiply = edit.create_material_expression(material, ue.MaterialExpressionMultiply, -100, 0)
    color = edit.create_material_expression(material, ue.MaterialExpressionVectorParameter, -480, -240)
    color.set_editor_property("parameter_name", "WearableTint")
    color.set_editor_property("default_value", ue.LinearColor(*tint))
    assert edit.connect_material_expressions(sample, "RGB", multiply, "A")
    assert edit.connect_material_expressions(color, "", multiply, "B")
    assert edit.connect_material_property(multiply, "", ue.MaterialProperty.MP_BASE_COLOR)
    assert library.save_loaded_asset(material)
    return material


for piece, material in (
    ("Rama_Dhoti", color_material("Fabric", (1.0, .43, .072, 1.0))),
    ("Ravana_ChestPlate", color_material("BlackMetal", (.27, .26, .30, 1.0))),
):
    matches = [path for path in library.list_assets(wardrobe, True)
               if path.rpartition(".")[2] == piece and "/SkeletalMeshes/" in path]
    assert matches, piece
    for path in matches:
        mesh = ue.load_asset(path)
        slots = list(mesh.get_editor_property("materials"))
        assert len(slots) == 1, path
        slots[0].set_editor_property("material_interface", material)
        mesh.set_editor_property("materials", slots)
        assert library.save_loaded_asset(mesh)
        ue.log(f"DHARMA MH WARDROBE MATERIAL {path} -> {material.get_name()}")
