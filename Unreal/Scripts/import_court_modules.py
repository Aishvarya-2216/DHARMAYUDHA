"""Import only three optimized modules and three FX into locally cooked content."""
import unreal as u
from pathlib import Path
p=Path(u.Paths.convert_relative_path_to_full(u.Paths.project_dir()))
lib=u.EditorAssetLibrary
base='/Game/Lanka/Production'
for file in sorted((p/'Build/CourtModules').glob('*.glb')):
    t=u.AssetImportTask()
    t.filename=str(file)
    t.destination_path=base
    t.replace_existing=True
    t.automated=True
    t.save=True
    u.AssetToolsHelpers.get_asset_tools().import_asset_tasks([t])
    meshes=[o for o in t.get_objects() if isinstance(o,u.StaticMesh)]
    assert len(meshes)==1,file
    mesh=meshes[0]
    u.log('COURT '+mesh.get_path_name()+' '+str(mesh.get_bounds()))
for path in lib.list_assets(base,True):
    tex=lib.load_asset(path)
    if isinstance(tex,u.Texture2D):
        tex.set_editor_property('max_texture_size',1024)
        lib.save_loaded_asset(tex,False)
for src,name in [('/Game/NiagaraExamples/FX_Sparks/NS_Spark_Burst','BladeImpact'),
                 ('/Game/NiagaraExamples/FX_Explosions/NS_Dirt_Explosion_Small','CourtImpact'),
                 ('/Game/Free_Magic/VFX_Niagara/NS_Free_Magic_Hit1','AstraImpact')]:
    path=base+'/'+name
    fx=lib.load_asset(path) if lib.does_asset_exist(path) else lib.duplicate_asset(src,path)
    assert isinstance(fx,u.NiagaraSystem),path
    assert lib.save_loaded_asset(fx,False)
    u.log('COURT '+fx.get_path_name())
