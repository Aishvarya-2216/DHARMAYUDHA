"""Import derived GLBs in an isolated folder. Preserve both original assemblies."""
import unreal as ue
from pathlib import Path
project=Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir()))
tools=ue.AssetToolsHelpers.get_asset_tools()
lib=ue.EditorAssetLibrary
folder='/Game/Fighters/Royal'
edit=ue.MaterialEditingLibrary
def skin():
    path=folder+'/M_RamaAzure'
    m=lib.load_asset(path) if lib.does_asset_exist(path) else tools.create_asset('M_RamaAzure',folder,ue.Material,ue.MaterialFactoryNew())
    edit.delete_all_material_expressions(m)
    edit.set_material_usage(m,ue.MaterialUsage.MATUSAGE_SKELETAL_MESH)
    def tex(name,sampler,y):
        t=edit.create_material_expression(m,ue.MaterialExpressionTextureSample,-700,y)
        t.set_editor_property('texture',ue.load_asset('/Game/Fighters/Rama/Rama/Textures/'+name))
        t.set_editor_property('sampler_type',sampler)
        return t
    base=tex('divine_male_character_3d_model_basecolor',ue.MaterialSamplerType.SAMPLERTYPE_COLOR,0)
    detail=tex('Rama_Microdetail_Normal',ue.MaterialSamplerType.SAMPLERTYPE_NORMAL,350)
    tint=edit.create_material_expression(m,ue.MaterialExpressionCustom,-340,0)
    inp=ue.CustomInput()
    inp.set_editor_property('input_name','Albedo')
    tint.set_editor_property('inputs',[inp])
    tint.set_editor_property('output_type',ue.CustomMaterialOutputType.CMOT_FLOAT3)
    tint.set_editor_property('code','''float mask=smoothstep(-.035,.025,Albedo.b-Albedo.r)*smoothstep(.025,.105,Albedo.g);
return lerp(Albedo,Albedo*float3(.32,.80,1.57),mask);''')
    assert edit.connect_material_expressions(base,'RGB',tint,'Albedo')
    assert edit.connect_material_property(tint,'',ue.MaterialProperty.MP_BASE_COLOR)
    assert edit.connect_material_property(detail,'RGB',ue.MaterialProperty.MP_NORMAL)
    lib.save_loaded_asset(m,False)
    return m

for name in ['Rama','Ravana']:
    task=ue.AssetImportTask()
    task.filename=str(project/'Build'/(name+'Royal.glb'))
    task.destination_path=folder
    task.automated=True
    task.replace_existing=True
    task.save=True
    tools.import_asset_tasks([task])
    imported=task.get_objects()
    for obj in imported:
        if isinstance(obj,ue.SkeletalMesh):
            slots=list(obj.get_editor_property('materials'))
            ue.log('DUEL MESH '+obj.get_path_name()+' '+str([str(x.material_slot_name) for x in slots]))
            if name=='Rama':
                for slot in slots:
                    if str(slot.material_slot_name)=='initialShadingGroup':slot.material_interface=ue.load_asset('/Game/Fighters/Rama/KodandaFinish/M_Kodanda_Gold')
                    if str(slot.material_slot_name)=='Rama_Physically_Based_Surface':slot.material_interface=skin()
                obj.set_editor_property('materials',slots)
                lib.save_loaded_asset(obj,False)
        if isinstance(obj,ue.AnimSequence):ue.log('DUEL SEQ '+obj.get_path_name())
    assert any(isinstance(a,ue.SkeletalMesh) for a in imported)
