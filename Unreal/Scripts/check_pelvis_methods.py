"""Check pelvis-related and root-related controller methods."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/pelvis_methods.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== Pelvis/Root controller methods ===\n")
    rig = tools.create_asset("PelvisTestRig", "/Game/MetaHumans/Retargeted", ue.IKRigDefinition, None)
    if rig:
        ctrl = ue.IKRigController.get_controller(rig)
        if ctrl:
            methods = [m for m in dir(ctrl) if not m.startswith('_')]
            pelvis_related = [m for m in methods if 'pelvis' in m.lower() or 'root' in m.lower()]
            f.write(f"Pelvis/Root related methods: {pelvis_related}\n")
            
            # Also check retarget definition
            try:
                defn = ctrl.get_retarget_definition()
                f.write(f"\nRetarget definition: {defn}\n")
                if defn:
                    defn_methods = [m for m in dir(defn) if not m.startswith('_')]
                    f.write(f"Definition methods: {defn_methods}\n")
            except Exception as e:
                f.write(f"\nget_retarget_definition FAILED: {e}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
