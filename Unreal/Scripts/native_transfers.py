"""Direct Fab-to-Fab transfer. Never load the legacy hero skeletons."""
import unreal as ue,json
from pathlib import Path
project=Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir()))
base=(project/'Scripts/rebuild_combat_retargeters.py').read_text(encoding='utf-8-sig')
exec(base[:base.index('def retarget(')])
catalog=json.loads((project/'Build/Library.json').read_text())
native='/Game/NativeRoster/'
e=ue.AnimPoseExtensions
def bones(mesh):
    return set(str(x) for x in e.get_bone_names(e.get_reference_pose(mesh.get_editor_property('skeleton'))))
pairs=[('Sparrow',who,'RMB_Drawback RMB_Loop RMB_Fire Primary_Fire_'+speed) for who,speed in [('Greystone','Slow'),('FengMao','Fast'),('Gideon','Med')]]
pairs += [('FengMao','Steel','Primary_A'),('Crunch','Steel','Ability_GutPunch'),('Rampage','Steel','Attack_Biped_Melee_A'),('Greystone','Kwang','Attack_C_Med')]
for hero,target_name,titles in pairs:
    row=catalog['Paragon'+hero]
    src=ue.load_asset(row['SkeletalMesh'][0])
    target=ue.load_asset(native+target_name+'/Body')
    names=bones(src)&bones(target)
    candidates={'Spine':('spine_01','spine_03'),'Neck':('neck_01','head')}
    for letter in 'lr':
        for group,start,end in [('Arm','upperarm','hand'),('Clavicle','clavicle','clavicle'),('Leg','thigh','ball'),('Thumb','thumb_01','thumb_03'),('Index','index_01','index_03'),('Middle','middle_01','middle_03')]:
            candidates[group+letter]=(start+'_'+letter,end+'_'+letter)
    CHAINS={k:('','',a,b) for k,(a,b) in candidates.items() if a in names and b in names}
    assert all(k in CHAINS for k in ('Arml','Armr','Spine')),CHAINS
    dest='/Game/Workbench/NativeTransfers/'+hero+'To'+target_name
    source_rig=rig(dest,'IK_From',src,False)
    target_rig=rig(dest,'IK_To',target,False)
    rt=asset(dest,'RTG_Combat',ue.IKRetargeter,ue.IKRetargetFactory)
    c=ue.IKRetargeterController.get_controller(rt)
    c.remove_all_ops()
    c.set_ik_rig(ue.RetargetSourceOrTarget.SOURCE,source_rig)
    c.set_ik_rig(ue.RetargetSourceOrTarget.TARGET,target_rig)
    c.add_default_ops()
    for i in reversed(range(c.get_num_retarget_ops())):
        if str(c.get_op_name(i)) in ('Root Motion','Run IK Rig'):c.remove_retarget_op(i)
    for key in CHAINS:assert c.set_source_chain(key,key,'FK Chains'),key
    LIBRARY.save_loaded_asset(rt,False)
    inputs=ue.IKRetargetBatchOperationInputs()
    inputs.source_mesh=src
    inputs.target_mesh=target
    inputs.ik_retarget_asset=rt
    inputs.target_path=native+target_name+'/'+hero
    inputs.overwrite_existing_files=True
    seqs=[next(s for s in row['AnimSequence'] if s.endswith('/'+title)) for title in titles.split()]
    inputs.assets_to_retarget=[LIBRARY.find_asset_data(path) for path in seqs]
    results=ue.IKRetargetEvaluationToolset.run_batch_retarget_with_results(inputs)
    assert len(results)==len(seqs) and all(r.status==ue.IKRetargetBatchAssetStatus.RETARGETED for r in results),hero
    LIBRARY.save_directory(inputs.target_path)
    for title in titles.split():
        obj=ue.load_asset(inputs.target_path+'/'+title)
        assert obj and obj.get_editor_property('skeleton')==target.get_editor_property('skeleton'),title
        ue.log_warning('DIRECT '+target_name+' '+title+' '+str(obj.get_editor_property('additive_anim_type')))
    ue.SystemLibrary.collect_garbage()
