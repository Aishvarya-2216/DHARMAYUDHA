"""Import derived GLBs in an isolated folder. Preserve both original assemblies."""
import unreal as ue
from pathlib import Path
project=Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir()))
tools=ue.AssetToolsHelpers.get_asset_tools()
lib=ue.EditorAssetLibrary
folder='/Game/Champions'
edit=ue.MaterialEditingLibrary
def skin():
    path=folder+'/M_'+name+'Skin'
    m=lib.load_asset(path) if lib.does_asset_exist(path) else tools.create_asset('M_'+name+'Skin',folder,ue.Material,ue.MaterialFactoryNew())
    maps='/Game/Fighters/Rama/Rama/Textures/'
    surface=maps+'Rama_Surface_MetallicRoughness'
    if not lib.does_asset_exist(surface):
        surface=folder+'/Textures/Rama_Surface_MetallicRoughness'
    for path in (maps+'divine_male_character_3d_model_basecolor',maps+'Rama_Microdetail_Normal',surface):
        if not lib.does_asset_exist(path):
            raise RuntimeError('Missing Rama texture before material rebuild: '+path)
    edit.delete_all_material_expressions(m)
    edit.set_material_usage(m,ue.MaterialUsage.MATUSAGE_SKELETAL_MESH)
    def tex(name,sampler,y):
        t=edit.create_material_expression(m,ue.MaterialExpressionTextureSample,-700,y)
        t.set_editor_property('texture',ue.load_asset(name if name.startswith('/') else maps+name))
        t.set_editor_property('sampler_type',sampler)
        return t
    base=tex('divine_male_character_3d_model_basecolor',ue.MaterialSamplerType.SAMPLERTYPE_COLOR,0)
    detail=tex('Rama_Microdetail_Normal',ue.MaterialSamplerType.SAMPLERTYPE_NORMAL,350)
    packed=ue.load_asset(surface)
    sampler=(ue.MaterialSamplerType.SAMPLERTYPE_MASKS if
             packed.get_editor_property('compression_settings')==ue.TextureCompressionSettings.TC_MASKS
             else ue.MaterialSamplerType.SAMPLERTYPE_LINEAR_COLOR)
    orm=tex(surface,sampler,650)
    assert edit.connect_material_property(orm,'G',ue.MaterialProperty.MP_ROUGHNESS)
    assert edit.connect_material_property(orm,'B',ue.MaterialProperty.MP_METALLIC)
    tint=edit.create_material_expression(m,ue.MaterialExpressionCustom,-340,0)
    inp=ue.CustomInput()
    inp.set_editor_property('input_name','Albedo')
    tint.set_editor_property('inputs',[inp])
    tint.set_editor_property('output_type',ue.CustomMaterialOutputType.CMOT_FLOAT3)
    tone={'Rama':'.46,.84,1.32','Meghnad':'.99,.61,.49','Hanuman':'1.52,.66,.37','Lakshmana':'1.45,.86,.52'}[name]
    tint.set_editor_property('code','''float mask=smoothstep(-.035,.025,Albedo.b-Albedo.r)*smoothstep(.025,.105,Albedo.g);
return lerp(Albedo,saturate(Albedo*float3(TONE)),mask);'''.replace('TONE',tone))
    assert edit.connect_material_expressions(base,'RGB',tint,'Albedo')
    assert edit.connect_material_property(tint,'',ue.MaterialProperty.MP_BASE_COLOR)
    assert edit.connect_material_property(detail,'RGB',ue.MaterialProperty.MP_NORMAL)
    edit.recompile_material(m)
    assert lib.save_loaded_asset(m,False)
    return m

for name in ['Rama','Ravana','Hanuman','Kumbhakarna','Lakshmana','Meghnad']:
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
            ue.log_warning('DUEL MESH '+obj.get_path_name()+' '+str([str(x.material_slot_name) for x in slots]))
            if name not in ('Ravana','Kumbhakarna'):
                for slot in slots:
                    if str(slot.material_slot_name)=='initialShadingGroup':slot.material_interface=ue.load_asset('/Game/Fighters/Rama/KodandaFinish/M_Kodanda_Gold')
                    if str(slot.material_slot_name)=='Rama_Physically_Based_Surface':slot.material_interface=skin()
                obj.set_editor_property('materials',slots)
                lib.save_loaded_asset(obj,False)
        if isinstance(obj,ue.AnimSequence):ue.log('DUEL SEQ '+obj.get_path_name())
    assert any(isinstance(a,ue.SkeletalMesh) for a in imported)
