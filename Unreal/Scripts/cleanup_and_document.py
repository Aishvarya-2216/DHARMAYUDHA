"""Clean up test assets and document retargeting blocker."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/cleanup_summary.txt"
if os.path.exists(output_path):
    os.remove(output_path)

library = ue.EditorAssetLibrary

with open(output_path, "w") as f:
    f.write("=== Cleanup and Retargeting Blocker Summary ===\n")
    
    # Clean up test assets
    test_assets = [
        "/Game/MetaHumans/Retargeted/TestRetargeter",
        "/Game/MetaHumans/Retargeted/Rama_SourceIKRig",
        "/Game/MetaHumans/Retargeted/Rama_TargetIKRig",
        "/Game/MetaHumans/Retargeted/Rama_Retargeter",
        "/Game/MetaHumans/Retargeted/TestRig3",
        "/Game/MetaHumans/Retargeted/ChainMapTest",
        "/Game/MetaHumans/Retargeted/CallMethodTest",
        "/Game/MetaHumans/Retargeted/EditPropTest",
        "/Game/MetaHumans/Retargeted/ModifyPropTest",
        "/Game/MetaHumans/Retargeted/FullPropsTest",
        "/Game/MetaHumans/Retargeted/OpStackTest",
        "/Game/MetaHumans/Retargeted/RetargetOpsTest",
        "/Game/MetaHumans/Retargeted/APITestRig",
        "/Game/MetaHumans/Retargeted/APITestRetargeter",
    ]
    
    f.write("\n--- Cleaning up test assets ---\n")
    for asset_path in test_assets:
        if library.does_asset_exist(asset_path):
            library.delete_asset(asset_path)
            f.write(f"  Deleted: {asset_path}\n")
        else:
            f.write(f"  Not found: {asset_path}\n")
    
    # Also clean up any orphaned TestRig etc.
    folder_assets = library.list_assets("/Game/MetaHumans/Retargeted", True, False)
    f.write(f"\nRemaining assets in /Game/MetaHumans/Retargeted: {len(folder_assets)}\n")
    for a in folder_assets:
        f.write(f"  {a}\n")
    
    f.write("\n=== BONE MAPPINGS DISCOVERED ===\n")
    f.write("\nRama Prototype (Mixamo naming): 104 bones\n")
    f.write("  Core skeleton:\n")
    f.write("    mixamorig_Hips -> pelvis\n")
    f.write("    mixamorig_Spine -> spine_01\n")
    f.write("    mixamorig_Spine1 -> spine_02\n")
    f.write("    mixamorig_Spine2 -> spine_03\n")
    f.write("    mixamorig_Neck -> neck_01\n")
    f.write("    mixamorig_Head -> head\n")
    f.write("    mixamorig_LeftShoulder -> clavicle_l\n")
    f.write("    mixamorig_LeftArm -> upperarm_l\n")
    f.write("    mixamorig_LeftForeArm -> lowerarm_l\n")
    f.write("    mixamorig_LeftHand -> hand_l\n")
    f.write("    mixamorig_RightShoulder -> clavicle_r\n")
    f.write("    mixamorig_RightArm -> upperarm_r\n")
    f.write("    mixamorig_RightForeArm -> lowerarm_r\n")
    f.write("    mixamorig_RightHand -> hand_r\n")
    f.write("    mixamorig_LeftUpLeg -> upperleg_l\n")
    f.write("    mixamorig_LeftLeg -> lowerleg_l\n")
    f.write("    mixamorig_LeftFoot -> foot_l\n")
    f.write("    mixamorig_LeftToeBase -> toe_l\n")
    f.write("    mixamorig_RightUpLeg -> upperleg_r\n")
    f.write("    mixamorig_RightLeg -> lowerleg_r\n")
    f.write("    mixamorig_RightFoot -> foot_r\n")
    f.write("    mixamorig_RightToeBase -> toe_r\n")
    f.write("  Plus weapon/socket bones and Sketchfab/FBX import artifacts\n\n")
    
    f.write("Ravana Prototype (Mixamo naming): 86 bones\n")
    f.write("  Same Mixamo core skeleton as Rama\n")
    f.write("  Plus Ravana_TenHead_Crown_Fan, Crystal_Sword_Prototype_* bones\n\n")
    
    f.write("MetaHuman Target (Unreal naming): 342 bones (shared metahuman_base_skel)\n")
    f.write("  root, pelvis, spine_01..05, neck_01..02, head,\n")
    f.write("  clavicle_l/r, upperarm_l/r, lowerarm_l/r, hand_l/r,\n")
    f.write("  detailed finger bones with bulge/side/half variants\n\n")
    
    f.write("\n=== BLOCKER ===\n")
    f.write("Programmatic IK Retargeting via Python is COMPLETELY BLOCKED:\n")
    f.write("1. IKRetargeter.RetargetOps is PROTECTED (cannot read/write)\n")
    f.write("2. IKRetargeter has NO public properties/methods to set source/target IK Rigs\n")
    f.write("3. IKRigDefinition.Skeleton is PROTECTED (cannot set)\n")
    f.write("4. Auto-generation fails: 'No characterization template fits the skeleton of the source mesh'\n")
    f.write("5. chain_settings MapProperty requires TargetChainSettings struct (0 init params)\n")
    f.write("6. retarget_fk/ik/poses/root are NOT callable (deprecated)\n\n")
    
    f.write("=== WORKAROUNDS NEEDED ===\n")
    f.write("1. GUI-based manual IK Rig creation + retarget chain setup\n")
    f.write("   (UIA worker is stuck - needs restart)\n")
    f.write("2. C++ code to set up retargeting programmatically\n")
    f.write("3. Legacy Animation Retargeter (untested via Python)\n")
    f.write("4. Pre-built retargeting from MetaHuman plugin content\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
