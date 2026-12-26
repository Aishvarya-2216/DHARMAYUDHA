import unreal as u, json
from pathlib import Path
p=Path(u.Paths.convert_relative_path_to_full(u.Paths.project_dir()))
root='/Game/Migrations/Melee/Characters/Mannequin_UE4/Animations/'
e=u.AnimPoseExtensions
source=u.load_asset('/Game/Characters/Mannequin_UE4/Meshes/SK_Mannequin_Skeleton')
bones=['pelvis','spine_01','spine_02','spine_03','neck_01','head']
for side in 'lr':
    bones += [a+'_'+side for a in ['thigh','calf','foot','ball','clavicle','upperarm','lowerarm','hand','middle_01','index_01','pinky_01']]
def sample(pose):
    frame={}
    for bone in bones:
        tr=e.get_bone_pose(pose,bone,u.AnimPoseSpaces.WORLD)
        frame[bone]=list(tr.translation.to_tuple())+[tr.rotation.x,tr.rotation.y,tr.rotation.z,tr.rotation.w]
    return frame
out={'bind':sample(e.get_reference_pose(source))}
clips=['Protector/Hit/Inplace/Protector_Hit_F','Protector/Hit/Inplace/Protector_Defense1_Hit','Protector/Hit/Inplace/Protector_Defense1_Loop','Protector/Battle/Inplace/Dodge/Protector_Dodge_R','Protector/Battle/Inplace/Dodge/Protector_Dodge_L','GreatSword/Battle/Inplace/GreatSword_Idle','Zweihander/Attack/Inplace/Zweihander_Attack08_4_ALL_Inplace','GreatSword/Hit/Inplace/GreatSword_Hit_F']
clips+=['GreatSword/Battle/Inplace/GreatSword_Attack0'+str(i) for i in (1,2,3,5)]
for path in clips:
    obj=u.load_asset(root+path)
    count=round(obj.get_play_length()*30)
    out[obj.get_name()]=[sample(e.get_anim_pose_at_time(obj,obj.get_play_length()*i/count,u.AnimPoseEvaluationOptions())) for i in range(count+1)]
(p/'Build/MeleeMotion.json').write_text(json.dumps(out))
