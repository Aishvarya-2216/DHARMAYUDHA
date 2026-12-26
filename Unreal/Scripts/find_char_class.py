"""Find the Character UClass for Blueprint creation."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/find_char_class.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

def log(msg):
    with open(output_path, "a") as f:
        f.write(msg + "\n")

# Try different ways to get Character class
approaches = [
    ("load_class(None, path)", lambda: ue.load_class(None, "/Script/Engine.Character")),
    ("load_class(path)", lambda: ue.load_class("/Script/Engine.Character")),
    ("find_class", lambda: ue.find_class("/Script/Engine.Character") if hasattr(ue, 'find_class') else None),
]

for name, func in approaches:
    try:
        cls = func()
        log(f"{name}: {cls.get_name() if cls else 'None'} - path: {cls.get_path_name() if cls else 'None'}")
    except Exception as e:
        log(f"{name}: ERROR - {e}")

# Also try loading BP_Mateo and checking its class hierarchy
bp_mateo = library.load_asset("/Game/MetaHumans/Gameplay/Mateo/BP_Mateo")
if bp_mateo:
    log(f"\nBP_Mateo class: {bp_mateo.get_class().get_name()}")
    try:
        parent = bp_mateo.get_class().get_super_class()
        log(f"BP_Mateo parent: {parent.get_name() if parent else 'None'}")
    except Exception as e:
        log(f"BP_Mateo parent error: {e}")

# Check if MetaHumanCharacter class is available
try:
    mh_char = ue.load_class(None, "/Script/MetaHuman.MetaHumanCharacter")
    log(f"\nMetaHumanCharacter class: {mh_char.get_name() if mh_char else 'None'}")
except Exception as e:
    log(f"MetaHumanCharacter error: {e}")

log(f"\n=== DONE ===")
