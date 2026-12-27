from pathlib import Path
import unreal as ue
project=Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir()))
source=(project/'Scripts/import_content.py').read_text(encoding='utf-8-sig')
exec(source[:source.index('def matte(')])
material('ShulaSteel',(.24,.265,.29),.32,.71)
material('BladeBronze',(.56,.29,.068),.34,.63)
material('SerpentEnergy',(0,0,0),.45,emissive=(.05,2.3,.85))
material('StormEnergy',(0,0,0),.45,emissive=(.18,1.65,5.2))
material('WrathEnergy',(0,0,0),.45,emissive=(2.45,.023,.15))
material('ShadowEnergy',(0,0,0),.45,emissive=(.48,.03,1.28))
material('SpiritWind',(0,0,0),.45,emissive=(1.35,.65,.14))
material('BowCord',(0,0,0),.4,emissive=(.48,.27,.095))
name='HiddenGear'
folder='/Game/Lanka/Materials'
m=assets.create_asset(name,folder,ue.Material,ue.MaterialFactoryNew()) if not library.does_asset_exist(folder+'/'+name) else library.load_asset(folder+'/'+name)
edit=ue.MaterialEditingLibrary
edit.delete_all_material_expressions(m)
m.set_editor_property('blend_mode',ue.BlendMode.BLEND_MASKED)
edit.set_material_usage(m,ue.MaterialUsage.MATUSAGE_SKELETAL_MESH)
node=edit.create_material_expression(m,ue.MaterialExpressionConstant,-330,0)
node.set_editor_property('r',0.)
assert edit.connect_material_property(node,'',ue.MaterialProperty.MP_OPACITY_MASK)
library.save_loaded_asset(m,False)
for file in sorted((project/'Build/Divine').glob('*.fbx')):
    objects=import_asset(file,'/Game/Lanka/Divine',file.stem)
    mesh=next(o for o in objects if isinstance(o,ue.StaticMesh))
    ue.log_warning('FORGED '+mesh.get_path_name()+' '+str(mesh.get_bounds().origin)+' '+str(mesh.get_bounds().box_extent))
exec((project/'Scripts/build_combat_audio.py').read_text(encoding='utf-8-sig'))
