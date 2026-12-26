"""Test add_retarget_chain with different goal name approaches."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/chain_test.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary
tools = ue.AssetToolsHelpers.get_asset_tools()

with open(output_path, "w") as f:
    f.write("=== Chain goal name test ===\n")
    
    rig = tools.create_asset("ChainTestRig", "/Game/MetaHumans/Retargeted", ue.IKRigDefinition, None)
    if not rig:
        f.write("Failed to create rig\n")
    else:
        ctrl = ue.IKRigController.get_controller(rig)
        mesh = library.load_asset("/Game/Fighters/Rama/Rama/SkeletalMeshes/Rama")
        ctrl.set_skeletal_mesh(mesh)
        
        # Try different approaches for goal name
        approaches = [
            ("empty string", ue.Name("")),
            ("none", ue.Name(None)),
            ("no goal", None),  # Might have default
        ]
        
        for label, goal in approaches:
            try:
                if goal is None:
                    # Try omitting the parameter
                    result = ctrl.add_retarget_chain(ue.Name("TestChain"), ue.Name("mixamorig_Spine"), ue.Name("mixamorig_Spine2"))
                else:
                    result = ctrl.add_retarget_chain(ue.Name("TestChain"), ue.Name("mixamorig_Spine"), ue.Name("mixamorig_Spine2"), goal)
                f.write(f"{label}: SUCCESS - result: {result}\n")
            except Exception as e:
                f.write(f"{label}: FAILED - {e}\n")
        
        # Check how many chains we have
        chains = ctrl.get_retarget_chains()
        f.write(f"\nChains after attempts: {len(chains)}\n")
        for c in chains:
            f.write(f"  {c}\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
