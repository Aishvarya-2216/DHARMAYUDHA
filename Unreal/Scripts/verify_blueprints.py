"""Verify saved MetaHuman gameplay Blueprints load correctly."""
import unreal as ue

library = ue.EditorAssetLibrary

for name, bp_path in [("Rama", "/Game/MetaHumans/Gameplay/Mateo/BP_Mateo"),
                       ("Ravana", "/Game/MetaHumans/Dominic/BP_Dominic")]:
    bp = library.load_asset(bp_path)
    if not bp:
        ue.log(f"DHARMA VERIFY {name}: FAILED to load {bp_path}")
        continue
    
    ue.log(f"DHARMA VERIFY {name}: Loaded {bp_path}, class={bp.get_class().get_name()}")
    
    gen_class = bp.generated_class if hasattr(bp, 'generated_class') else None
    if gen_class:
        ue.log(f"DHARMA VERIFY {name}: Generated class={gen_class.get_name()}")
    
    # Try to find the mesh component via default object
    default_obj = bp.get_default_object()
    if default_obj:
        # Look for components on the default object
        for attr_name in dir(default_obj):
            if 'mesh' in attr_name.lower() or 'skeletal' in attr_name.lower():
                try:
                    attr = getattr(default_obj, attr_name)
                    if attr and hasattr(attr, 'skeletal_mesh'):
                        sm = attr.skeletal_mesh
                        if sm:
                            ue.log(f"DHARMA VERIFY {name}: Mesh via {attr_name}={sm.get_path_name()}")
                            skel = sm.skeleton
                            if skel:
                                ue.log(f"DHARMA VERIFY {name}: Skeleton={skel.get_path_name()}")
                                try:
                                    ref_pose = skel.get_reference_pose()
                                    if ref_pose:
                                        ue.log(f"DHARMA VERIFY {name}: Bones={ref_pose.get_num_transforms()}")
                                except Exception as e:
                                    ue.log(f"DHARMA VERIFY {name}: Reference pose error: {e}")
                except Exception:
                    pass
    
    ue.log(f"DHARMA VERIFY {name}: Done")

ue.log("DHARMA VERIFY COMPLETE")
