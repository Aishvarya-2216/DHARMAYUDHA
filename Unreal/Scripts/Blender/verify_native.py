from pathlib import Path
import bpy, json
folder=Path(__file__).resolve().parents[2]/'Build/Vanara'
out={}
for name in ['Greystone','FengMao','Vanara','Kwang','Gideon','Steel']:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(folder/(name+'.fbx')),use_anim=False)
    arm,=[x for x in bpy.context.scene.objects if x.type=='ARMATURE']
    meshes=[x for x in bpy.context.scene.objects if x.type=='MESH' and x.find_armature()==arm]
    assert meshes and all(len(x.vertex_groups)>0 for x in meshes)
    out[name]={'bones':len(arm.data.bones),'vertices':sum(len(x.data.vertices) for x in meshes),'meshes':len(meshes),'tail':[b.name for b in arm.data.bones if 'tail' in b.name.lower()]}
    print('VALIDATED',name,out[name]['bones'],out[name]['vertices'])
(folder/'validated.json').write_text(json.dumps(out,indent=2))
