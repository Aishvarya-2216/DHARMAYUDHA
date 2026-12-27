"""Create isolated native mesh and clip copies. Only these packages and hard dependencies enter the cook."""
import unreal as u,json
from pathlib import Path
p=Path(u.Paths.convert_relative_path_to_full(u.Paths.project_dir()))
catalog=json.loads((p/'Build/Library.json').read_text())
lib=u.EditorAssetLibrary
groups=[
 ('Greystone','HitReact_Front Death Attack_A_Fast Attack_B_Fast Attack_C_Fast Attack_D_Fast Cast Ability_R'),
 ('Kwang','Hitreact_Fwd Death_Bwd PrimaryAttack_A_Slow PrimaryAttack_B_Slow PrimaryAttack_C_Slow PrimaryAttack_D_Slow Ability_RMB Ability_R'),
 ('SunWukong','HitReact_Front Death Primary_Melee_A_Slow Primary_Melee_B_Slow Primary_Melee_C_Slow Primary_Melee_D_Slow Primary_Melee_Air Cast'),
 ('Steel','Steel_HitReact_Front Steel_Death_A Steel_Attack_Melee_A Steel_Attack_Melee_B Steel_Attack_Melee_C Steel_Attack_Air_Light Steel_Attack_GuardBreak_A Steel_Ability_GroundSmash_End'),
 ('FengMao','HitReact_Fwd Death_Fwd Primary_A Primary_B Primary_C Primary_D Fast_Attack_Var_A Dash_Attack'),
 ('Gideon','HitReact_Front Death_Fwd Primary_Attack_A_Medium Primary_Attack_B_Medium Primary_Attack_C_Medium Primary_Attack_A_Medium Cast Primary_Attack_C_Medium')]
for index,(hero,names) in enumerate(groups):
    assets=catalog['Paragon'+hero]
    paths={s.split('/')[-1].lower():s for s in assets['AnimSequence']}
    base='/Game/NativeRoster/'+hero+'/'
    def copy(src,label):
        dest=base+label
        obj=lib.load_asset(dest) if lib.does_asset_exist(dest) else lib.duplicate_asset(src,dest)
        assert obj,src
        assert lib.save_loaded_asset(obj,False)
        return obj
    # The registry can reorder alternate skins across editor launches.
    body_name={'Kwang':'KwangAlbino','SunWukong':'Wukong','FengMao':'FengMao_GDC'}.get(hero,hero)
    body_path,=[path for path in assets['SkeletalMesh'] if path.rsplit('/',1)[-1]==body_name]
    mesh=copy(body_path,'Body')
    common='Steel_Idle_Combat Steel_Jog_Fwd_Combat Steel_Jog_Bwd_Combat Steel_Jump_Mid' if hero=='Steel' else 'Idle Jog_Fwd Jog_Bwd '+('Jump_In_Place_Apex' if hero=='Gideon' else 'Jump_Apex')
    for name,label in zip((common+' '+names).split(),'Ready Advance Retreat Leap Hurt Fall Quick Heavy Hook Sweep Special Ultimate'.split()):
        path=paths.get(name.lower())
        if not path:raise RuntimeError(hero+name)
        seq=copy(path,label)
        assert seq.get_editor_property('skeleton')==mesh.get_editor_property('skeleton'),path
    u.log_warning('READY '+hero)
    u.SystemLibrary.collect_garbage()
