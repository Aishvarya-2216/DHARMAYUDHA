"""Bake local licensed Melee sequences to the active gameplay skeletons via UE IK."""
from pathlib import Path
import unreal as ue
project=Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir()))
base=(project/'Scripts/rebuild_combat_retargeters.py').read_text(encoding='utf-8-sig')
exec(base[:base.index('def retarget(')])
CHAINS['Spine']=('Spine','Spine2','spine_01','spine_03')
for side,suffix in [('Left','l'),('Right','r')]:
    CHAINS[side+'Shoulder']=(side+'Shoulder',side+'Shoulder','clavicle_'+suffix,'clavicle_'+suffix)
    CHAINS[side+'Arm']=(side+'Arm',side+'Hand','upperarm_'+suffix,'hand_'+suffix)
    for finger in ['Thumb','Index','Middle','Ring','Pinky']:
        CHAINS[side+finger]=(side+'Hand'+finger+'1',side+'Hand'+finger+'3',finger.lower()+'_01_'+suffix,finger.lower()+'_03_'+suffix)
source=ue.load_asset('/Game/Characters/Mannequin_UE4/Meshes/SK_Mannequin')
root='/Game/Migrations/Melee/Characters/Mannequin_UE4/Animations/'
folder='/Game/Fighters/DuelMotion'
source_rig=rig(folder,'IK_Melee',source,False)
for name in ['Ravana','Rama']:
    target=ue.load_asset(f'/Game/Fighters/{name}/{name}/SkeletalMeshes/{name}')
    dest=folder+'/'+name
    target_rig=rig(dest,'IK_Duel',target,True)
    rt=asset(dest,'RTG_Melee',ue.IKRetargeter,ue.IKRetargetFactory)
    c=ue.IKRetargeterController.get_controller(rt)
    c.remove_all_ops()
    c.set_ik_rig(ue.RetargetSourceOrTarget.SOURCE,source_rig)
    c.set_ik_rig(ue.RetargetSourceOrTarget.TARGET,target_rig)
    c.add_default_ops()
    for i in reversed(range(c.get_num_retarget_ops())):
        if str(c.get_op_name(i)) in ('Root Motion','Run IK Rig'): c.remove_retarget_op(i)
    for key in CHAINS: assert c.set_source_chain(key,key,'FK Chains'),key
    ue.log('ALIGN '+str([a for a in dir(c) if 'align' in a]))
    LIBRARY.save_loaded_asset(rt,False)
    clips=['Protector/Hit/Inplace/Protector_Hit_F','Protector/Battle/Inplace/Dodge/Protector_Dodge_R','Protector/Battle/Inplace/Dodge/Protector_Dodge_L']
    if name=='Ravana':
        clips += ['GreatSword/Battle/Inplace/GreatSword_Attack0'+str(i) for i in (1,2,3,5)]
        clips += ['Zweihander/Attack/Inplace/Zweihander_Attack08_4_ALL_Inplace','GreatSword/Hit/Inplace/GreatSword_Hit_F']
        clips += [str(f.relative_to(project/'Content'/root[6:]).with_suffix('')).replace(chr(92),'/') for f in (project/'Content'/root[6:]).rglob('GreatSword_Idle.uasset') if 'Inplace' in str(f)]
    inputs=ue.IKRetargetBatchOperationInputs()
    inputs.source_mesh=source
    inputs.target_mesh=target
    inputs.ik_retarget_asset=rt
    inputs.target_path=dest+'/Sequences'
    inputs.overwrite_existing_files=True
    seqs=[ue.load_asset(root+p) for p in clips]
    for s in seqs: ue.log('MELEE '+str(s)+' '+str(s.get_editor_property('skeleton') if s else 'missing'))
    inputs.assets_to_retarget=[LIBRARY.find_asset_data(s.get_path_name()) for s in seqs if s]
    results=ue.IKRetargetEvaluationToolset.run_batch_retarget_with_results(inputs)
    ue.log('BAKED '+name+' '+str([str(r.status) for r in results]))
    LIBRARY.save_directory(inputs.target_path)
