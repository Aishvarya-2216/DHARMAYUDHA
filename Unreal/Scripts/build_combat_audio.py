"""Materialise the six original one-shot effects as editable UE MetaSounds."""
import unreal as u
from pathlib import Path
p=Path(u.Paths.convert_relative_path_to_full(u.Paths.project_dir()))
folder='/Game/Lanka/Foley'
lib=u.EditorAssetLibrary
system=u.get_engine_subsystem(u.MetaSoundBuilderSubsystem)
editor=u.get_editor_subsystem(u.MetaSoundEditorSubsystem)
success=u.MetaSoundBuilderResult.SUCCEEDED
for wav in sorted((p/'Build/Foley').glob('*.wav')):
    key='MS_'+wav.stem
    if lib.does_asset_exist(folder+'/'+key):continue
    t=u.AssetImportTask()
    t.filename=str(wav)
    t.destination_path=folder
    t.replace_existing=True
    t.automated=True
    t.save=True
    u.AssetToolsHelpers.get_asset_tools().import_asset_tasks([t])
    wave=lib.load_asset(folder+'/'+wav.stem)
    assert wave
    b,start,end,channels,res=system.create_source_builder(key)
    assert res==success
    cls=u.MetasoundFrontendClassName()
    for prop,val in [('namespace','UE'),('name','Wave Player'),('variant','Mono')]:
        cls.set_editor_property(prop,val)
    player,res=b.add_node_by_class_name(cls,1)
    assert res==success
    def pin(name,output=False):
        fn=b.find_node_output_by_name if output else b.find_node_input_by_name
        handle,r=fn(player,name)
        assert r==success,name
        return handle
    assert b.set_node_input_default(pin('Wave Asset'),system.create_object_meta_sound_literal(wave))==success
    assert b.connect_nodes(start,pin('Play'))==success
    assert b.connect_nodes(pin('On Finished',True),end)==success
    assert b.connect_nodes(pin('Out Mono',True),channels[0])==success
    asset,res=editor.build_to_asset(b,'DHARMAYUDHA',key,folder)
    assert res==success
    assert lib.save_asset(folder+'/'+key,False)
