"""Offline only. Transfer selected hero clips onto the existing mannequin bridge."""
from pathlib import Path
import json,unreal as ue
project=Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir()))
base=(project/'Scripts/rebuild_combat_retargeters.py').read_text(encoding='utf-8-sig')
exec(base[:base.index('def retarget(')])
sample_code=(project/'Scripts/export_melee_motion.py').read_text(encoding='utf-8-sig')
exec(sample_code[:sample_code.index('out={')])
catalog=json.loads((project/'Build/Library.json').read_text())
CHAINS['Spine']=('Spine','Spine2','spine_01','spine_03')
for side,letter in [('Left','l'),('Right','r')]:
    CHAINS[side+'Arm']=('','','upperarm_'+letter,'hand_'+letter)
    CHAINS[side+'Clavicle']=('','','clavicle_'+letter,'clavicle_'+letter)
    for f in ('index','middle'):
        CHAINS[side+f]=('','',f+'_01_'+letter,f+'_03_'+letter)
folder='/Game/Workbench/Duel'
target=ue.load_asset('/Game/Characters/Mannequin_UE4/Meshes/SK_Mannequin')
bridge=rig(folder,'IK_Bridge',target,False)
out={}
all_chains=dict(CHAINS)
for hero,picks in [('Sparrow',{'Primary_Fire_Med':'Sunshot','Jog_Fwd':'HunterStep'}),
                   ('Kwang',{'PrimaryAttack_A_Slow':'KingsCut','PrimaryAttack_B_Slow':'ReturnCut','Jog_Fwd':'RoyalAdvance','Idle':'WarGuard'}),
                   ('Greystone',{'Attack_C_Med':'Earthbreaker'}),
                   ('SunWukong',{'Idle':'WindGuard','Jog_Fwd':'WindStep','Jump_Apex':'WindLeap','Primary_Melee_A_Slow':'GadaArc','Primary_Melee_B_Slow':'GadaReturn','Primary_Melee_Air':'MountainFall'}),
                   ('Rampage',{'Idle_Biped':'TitanGuard','Attack_Biped_Melee_A':'TitanClout'}),
                   ('Crunch',{'Ability_GutPunch':'IronFist'}),
                   ('Steel',{'Steel_Ability_GroundSmash_End':'TitanSlam','Steel_Ability_Block_Idle':'IronGuard'}),
                   ('FengMao',{'Idle':'PrinceGuard','Jog_Fwd':'PrinceStep','Fast_Attack_Var_A':'PrinceCut'}),
                   ('Sevarog',{'Idle':'ShadeGuard','Swing1_Medium':'ShadeCut'}),
                   ('Gideon',{'Cast':'SnareCast'})]:
    try:
        row=catalog['Paragon'+hero]
        dest=folder+'/'+hero
        src=ue.load_asset(row['SkeletalMesh'][0])
        names=set(str(x) for x in e.get_bone_names(e.get_reference_pose(src.get_editor_property('skeleton'))))
        CHAINS={k:v for k,v in all_chains.items() if v[2] in names and v[3] in names}
        for letter,side in [('l','Left'),('r','Right')]:
            if side+'Leg' not in CHAINS and 'foot_'+letter in names:CHAINS[side+'Leg']=('','','thigh_'+letter,'foot_'+letter)
        ue.log('SKELETON '+hero+' '+str(list(CHAINS.keys())))
        definition=rig(dest,'IK_'+hero,src,False)
        rt=asset(dest,'RTG_'+hero,ue.IKRetargeter,ue.IKRetargetFactory)
        c=ue.IKRetargeterController.get_controller(rt)
        c.remove_all_ops()
        c.set_ik_rig(ue.RetargetSourceOrTarget.SOURCE,definition)
        c.set_ik_rig(ue.RetargetSourceOrTarget.TARGET,bridge)
        c.add_default_ops()
        for i in reversed(range(c.get_num_retarget_ops())):
            if str(c.get_op_name(i)) in ('Root Motion','Run IK Rig'):c.remove_retarget_op(i)
        for key in CHAINS:assert c.set_source_chain(key,key,'FK Chains'),key
        LIBRARY.save_loaded_asset(rt,False)
        inputs=ue.IKRetargetBatchOperationInputs()
        inputs.source_mesh=src
        inputs.target_mesh=target
        inputs.ik_retarget_asset=rt
        inputs.target_path=dest+'/Clips'
        inputs.overwrite_existing_files=True
        seqs=[next(s for s in row['AnimSequence'] if s.endswith('/'+title)) for title in picks]
        inputs.assets_to_retarget=[LIBRARY.find_asset_data(path) for path in seqs]
        results=ue.IKRetargetEvaluationToolset.run_batch_retarget_with_results(inputs)
        assert len(results)==len(seqs) and all(r.status==ue.IKRetargetBatchAssetStatus.RETARGETED for r in results),hero
        LIBRARY.save_directory(inputs.target_path)
        for title,alias in picks.items():
            obj=ue.load_asset(inputs.target_path+'/'+title)
            assert obj and obj.get_editor_property('skeleton')==source,title
            length=obj.get_play_length()
            count=max(1,round(length*30))
            out[alias]=[sample(e.get_anim_pose_at_time(obj,length*i/count,ue.AnimPoseEvaluationOptions())) for i in range(count+1)]
            ue.log('ROYAL MOTION '+alias+' '+str(count))
        (project/'Build/FabMotion.json').write_text(json.dumps(out))
    except Exception as ex:
        ue.log_warning('ROYAL SKIPPED '+hero+' '+repr(ex))
