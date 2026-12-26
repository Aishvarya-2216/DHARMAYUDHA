"""Verify the Kodanda gold material applies only to the initialShadingGroup bow slot."""
import unreal as ue

library = ue.EditorAssetLibrary
fighter = ue.load_asset("/Game/Fighters/Rama/Rama/SkeletalMeshes/Rama")
assert fighter, "Rama skeletal mesh not found"
materials = list(fighter.get_editor_property("materials"))
gold = library.load_asset("/Game/Fighters/Rama/KodandaFinish/M_Kodanda_Gold")
assert gold, "Kodanda gold material not found"

gold_slots = []
for slot in materials:
    name = str(slot.get_editor_property("material_slot_name"))
    mi = slot.get_editor_property("material_interface")
    mi_name = mi.get_path_name() if mi is not None else "None"
    print(f"slot={name!r} material={mi_name}")
    if name == "initialShadingGroup":
        assert mi is not None and mi.get_path_name() == gold.get_path_name(), (
            f"initialShadingGroup does not reference M_Kodanda_Gold: {mi_name}"
        )
        gold_slots.append(name)

assert len(gold_slots) == 1, f"gold material on {len(gold_slots)} slots: {gold_slots}"
print("VERIFIED: M_Kodanda_Gold applies only to the initialShadingGroup bow slot")
