"""Resolve specific production source assets, without redirecting the playable roster."""
import json,csv
from pathlib import Path
project=Path(__file__).resolve().parents[1]
out=project/'Build'
catalog=json.loads((out/'Library.json').read_text())
deps=json.loads((out/'LibraryDeps.json').read_text())
rows=[]
def candidate(hero,role,source,name,kind='AnimSequence'):
    pack='MetaHumans' if source=='MetaHumans' else 'Paragon'+source
    paths=[x for x in catalog[pack][kind] if x.rsplit('/',1)[-1]==name]
    if len(paths)!=1:raise ValueError((pack,name,paths))
    path=paths[0]
    asset=project/'Content'/(path.removeprefix('/Game/')+'.uasset')
    with asset.open('rb') as handle:
        if handle.read(4)!=bytes.fromhex('c1832a9e'):raise ValueError('Invalid Unreal package '+str(asset))
    skeletons=[d for d in deps.get(path,[]) if 'skeleton' in d.lower()]
    if kind=='AnimSequence' and not skeletons:raise ValueError('No skeleton dependency for '+path)
    rows.append(dict(hero=hero,role=role,type=kind,package=path,skeleton_dependencies=skeletons))
for hero in ['Rama','Ravana']:
    candidate(hero,'body','MetaHumans','SKM_MH_'+hero+'_BodyMesh','SkeletalMesh')
for hero in ['Rama','Meghnad','Lakshmana']:
    candidate(hero,'archery','Sparrow','Primary_Fire_Med')
candidate('Rama','movement','Greystone','Jog_Fwd')
candidate('Ravana','sword','Kwang','PrimaryAttack_A_Slow')
candidate('Ravana','sword follow-up','Greystone','Attack_B_Fast')
candidate('Lakshmana','movement','FengMao','Jog_Fwd')
candidate('Hanuman','agility','SunWukong','Jog_Fwd_L_Combat')
candidate('Hanuman','gada adaptation','SunWukong','Primary_Melee_A_Slow')
candidate('Meghnad','magic stance','Sevarog','Cast')
candidate('Meghnad','magic impact','Gideon','P_Gideon_MeteorBigImpact','ParticleSystem')
candidate('Kumbhakarna','heavy strike','Rampage','Attack_Biped_Melee_A')
candidate('Kumbhakarna','combo','Crunch','Ability_Combo_01')
candidate('Kumbhakarna','ground smash','Steel','Steel_Ability_GroundSmash_End')
(out/'ProductionSources.json').write_text(json.dumps(rows,indent=2))
print(len(rows),'source packages verified on disk. Retarget and render tests required.')
