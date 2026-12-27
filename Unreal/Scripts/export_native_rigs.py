from pathlib import Path
import unreal as u,json
p=Path(u.Paths.convert_relative_path_to_full(u.Paths.project_dir()))/'Build'
lib=json.loads((p/'Library.json').read_text())
folder=p/'Vanara'
folder.mkdir(exist_ok=True)
for who in ['SunWukong','FengMao','Steel','Gideon','Greystone','Kwang','Rampage']:
    pack=lib['Paragon'+who]
    mesh=u.load_asset(pack['SkeletalMesh'][0])
    pose=u.AnimPoseExtensions.get_reference_pose(mesh.get_editor_property('skeleton'))
    bones=[str(b) for b in u.AnimPoseExtensions.get_bone_names(pose)]
    slots=[(str(slot.material_slot_name),slot.material_interface.get_path_name() if slot.material_interface else '') for slot in mesh.get_editor_property('materials')]
    (folder/(who+'.json')).write_text(json.dumps(dict(bones=bones,slots=slots)))
    if who!='Rampage':
        opt=u.FbxExportOption()
        opt.set_editor_property('level_of_detail',False)
        opt.set_editor_property('collision',False)
        task=u.AssetExportTask()
        task.object=mesh
        task.filename=str(folder/('Vanara.fbx' if who=='SunWukong' else who+'.fbx'))
        task.options=opt
        task.automated=True
        task.prompt=False
        task.replace_identical=True
        assert u.Exporter.run_asset_export_task(task)
