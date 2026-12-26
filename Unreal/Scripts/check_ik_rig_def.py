"""Check IK Rig Definition API for manual chain creation."""
import unreal as ue
from unreal import IKRigDefinitionFactory

tools = ue.AssetToolsHelpers.get_asset_tools()
library = ue.EditorAssetLibrary
folder = "/Game/MetaHumans/Retargeted/Rama"
library.make_directory(folder)

rig_def = tools.create_asset("TestIKRig", folder, ue.IKRigDefinition, IKRigDefinitionFactory())
ue.log(f"DHARMA IK RIG created: {rig_def.get_path_name()}")

# Check all methods
methods = [m for m in dir(rig_def) if not m.startswith('_')]
ue.log(f"DHARMA IK RIG methods: {methods}")

# Try to access chains property
for prop in ['chains', 'get_chains', 'set_chains', 'add_chain', 'remove_chain', 'setup', 'build', 'initialize']:
    try:
        attr = getattr(rig_def, prop, None)
        if attr is not None:
            ue.log(f"DHARMA IK RIG has {prop}: {type(attr).__name__}")
    except Exception as e:
        ue.log(f"DHARMA IK RIG {prop} error: {e}")

ue.log("DHARMA IK API CHECK COMPLETE")
