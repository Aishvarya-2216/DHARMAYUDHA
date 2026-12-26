import unreal as u, json
from pathlib import Path
p=Path(u.Paths.convert_relative_path_to_full(u.Paths.project_dir()))
e=u.AnimPoseExtensions
u.log('SAMPLE '+str(e.get_anim_pose_at_time.__doc__))
u.log('SAMPLE '+str(u.IKRetargeterController.auto_align_all_bones.__doc__))
u.log('SAMPLE '+str(u.load_asset('/Game/Migrations/Melee/CombatSystem/Meshes/Weapons/SM_GreatSword_00').get_bounding_box()))
out={}
for folder in ['/Game/Fighters/DuelMotion/Ravana/Sequences','/Game/Fighters/Rama/Rama/SkeletalMeshes','/Game/Fighters/Ravana/Ravana/SkeletalMeshes']:
 for a in u.EditorAssetLibrary.list_assets(folder,False):
  obj=u.load_asset(a)
  if not isinstance(obj,u.AnimSequence):continue
  label=obj.get_name()
  out[label]=[]
  for i in range(41):
   pose=e.get_anim_pose_at_time(obj,obj.get_play_length()*i/40,u.AnimPoseEvaluationOptions())
   frame={}
   for bone in ('Hips','Head','RightHand','LeftHand','LeftFoot','RightFoot','RightToeBase','LeftToeBase','RightHandIndex1'):
    tr=e.get_bone_pose(pose,'mixamorig_'+bone,u.AnimPoseSpaces.WORLD)
    frame[bone]=[round(v,2) for v in tr.translation.to_tuple()]
   out[label].append(frame)
(p/'Build/MotionSamples.json').write_text(json.dumps(out))
